-- SnapThrift, smaller version. Step 1 of 3: everything the Must have features need, 20 tables.
-- PostgreSQL 16 with pgvector. Steps 2 and 3 can be added later without changing this one.
BEGIN;
CREATE EXTENSION IF NOT EXISTS citext;
CREATE EXTENSION IF NOT EXISTS vector;
CREATE SCHEMA research;

-- ============ Accounts and catalogue ============
CREATE TABLE users (
  id                 bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email              citext NOT NULL UNIQUE CHECK (length(email) <= 254 AND email LIKE '%_@_%'),
  password_hash      text NOT NULL,
  role               text NOT NULL DEFAULT 'user' CONSTRAINT users_role_check CHECK (role IN ('user','admin')),
  status             text NOT NULL DEFAULT 'active' CONSTRAINT users_status_check CHECK (status IN ('active','blocked','deleted')),
  email_verified_at  timestamptz,
  terms_accepted_at  timestamptz NOT NULL DEFAULT now(),
  session_version    integer NOT NULL DEFAULT 1,
  full_name          text NOT NULL CHECK (length(full_name) BETWEEN 1 AND 100),
  phone              text CHECK (phone ~ '^\+?[0-9 -]{7,20}$'),
  area               text CHECK (length(area) <= 120),
  photo_path         text,
  store_name         text CHECK (length(store_name) BETWEEN 1 AND 60),
  store_about        text CHECK (length(store_about) <= 500),
  store_area         text CHECK (length(store_area) <= 120),
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE user_tokens (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  purpose     text NOT NULL CONSTRAINT user_tokens_purpose_check CHECK (purpose IN ('verify_email','reset_password')),
  token_hash  text NOT NULL UNIQUE,
  new_email   citext,
  expires_at  timestamptz NOT NULL,
  used_at     timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT user_tokens_new_email_check CHECK (new_email IS NULL OR purpose = 'verify_email')
);
CREATE INDEX user_tokens_user_idx ON user_tokens (user_id);
CREATE TABLE categories (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name        citext NOT NULL UNIQUE CHECK (length(name) BETWEEN 1 AND 40),
  sort_order  smallint NOT NULL DEFAULT 0,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE listings (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  seller_id        bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  category_id      bigint NOT NULL REFERENCES categories ON DELETE RESTRICT,
  size             text NOT NULL CONSTRAINT listings_size_check CHECK (size IN ('XS','S','M','L','XL','36','37','38','39','40','41','42','43','44','45')),
  colour           text NOT NULL CHECK (length(colour) BETWEEN 1 AND 30),
  brand            text CHECK (length(brand) BETWEEN 1 AND 60),
  title            text NOT NULL CHECK (length(btrim(title)) BETWEEN 1 AND 100),
  description      text NOT NULL CHECK (length(btrim(description)) BETWEEN 1 AND 500),
  condition        text NOT NULL CONSTRAINT listings_condition_check CHECK (condition IN ('like_new','good','worn')),
  price_npr        integer NOT NULL CHECK (price_npr > 0),
  status           text NOT NULL DEFAULT 'available' CONSTRAINT listings_status_check CHECK (status IN ('available','unavailable','sold')),
  sold_at          timestamptz,
  hidden_at        timestamptz,
  deleted_at       timestamptz,
  search_document  tsvector NOT NULL DEFAULT ''::tsvector,
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT listings_sold_at_check CHECK ((status = 'sold') = (sold_at IS NOT NULL))
);
CREATE INDEX listings_search_idx   ON listings USING gin (search_document);
CREATE INDEX listings_seller_idx   ON listings (seller_id, status);
CREATE INDEX listings_category_idx ON listings (category_id);
CREATE INDEX listings_newest_idx   ON listings (created_at DESC) WHERE status = 'available' AND hidden_at IS NULL AND deleted_at IS NULL;
CREATE TABLE listing_images (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  listing_id    bigint NOT NULL REFERENCES listings ON DELETE CASCADE,
  position      smallint NOT NULL CHECK (position >= 1),
  file_path     text NOT NULL UNIQUE,
  content_type  text NOT NULL CONSTRAINT listing_images_type_check CHECK (content_type IN ('image/jpeg','image/png','image/webp')),
  size_bytes    integer NOT NULL CONSTRAINT listing_images_size_check CHECK (size_bytes BETWEEN 1 AND 10485760),
  width         integer NOT NULL CHECK (width > 0),
  height        integer NOT NULL CHECK (height > 0),
  index_status  text NOT NULL DEFAULT 'pending' CONSTRAINT listing_images_index_check CHECK (index_status IN ('pending','ready','failed')),
  created_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (listing_id, position) DEFERRABLE INITIALLY IMMEDIATE
);
CREATE INDEX listing_images_to_index_idx ON listing_images (created_at) WHERE index_status = 'pending';

-- ============ Image model and embeddings ============
CREATE TABLE embedding_models (
  id          smallint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name        text NOT NULL,
  version     text NOT NULL,
  dimensions  smallint NOT NULL DEFAULT 512 CHECK (dimensions = 512),
  is_active   boolean NOT NULL DEFAULT false,
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (name, version)
);
CREATE UNIQUE INDEX embedding_models_one_active_idx ON embedding_models (is_active) WHERE is_active;
CREATE TABLE visual_embeddings (
  listing_image_id  bigint NOT NULL REFERENCES listing_images ON DELETE CASCADE,
  model_id          smallint NOT NULL REFERENCES embedding_models ON DELETE CASCADE,
  embedding         vector(512) NOT NULL,
  created_at        timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (listing_image_id, model_id)
);
CREATE INDEX visual_embeddings_model_idx ON visual_embeddings (model_id);

-- ============ Reports and moderation ============
CREATE TABLE reports (
  id                bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  reporter_id       bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  listing_id        bigint REFERENCES listings ON DELETE CASCADE,
  reported_user_id  bigint REFERENCES users ON DELETE CASCADE,
  reason            text NOT NULL CONSTRAINT reports_reason_check CHECK (reason IN ('wrong_details','photos_not_of_item','not_secondhand_clothing','did_not_turn_up','other')),
  details           text CHECK (length(details) <= 1000),
  status            text NOT NULL DEFAULT 'open' CONSTRAINT reports_status_check CHECK (status IN ('open','resolved')),
  result            text CONSTRAINT reports_result_check CHECK (result IN ('listing_hidden','user_blocked','dismissed')),
  admin_note        text,
  resolved_by       bigint REFERENCES users ON DELETE SET NULL,
  resolved_at       timestamptz,
  created_at        timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT reports_one_target CHECK (num_nonnulls(listing_id, reported_user_id) = 1),
  CONSTRAINT reports_resolved_check CHECK ((status = 'resolved') = (result IS NOT NULL AND resolved_at IS NOT NULL))
);
CREATE INDEX reports_status_idx ON reports (status, created_at DESC);
CREATE UNIQUE INDEX reports_open_listing_idx ON reports (reporter_id, listing_id) WHERE status = 'open' AND listing_id IS NOT NULL;
CREATE UNIQUE INDEX reports_open_user_idx ON reports (reporter_id, reported_user_id) WHERE status = 'open' AND reported_user_id IS NOT NULL;
CREATE TABLE moderation_actions (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  admin_id        bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  action          text NOT NULL CONSTRAINT moderation_actions_action_check CHECK (action IN ('hide_listing','show_listing','block_user','unblock_user')),
  listing_id      bigint REFERENCES listings ON DELETE CASCADE,
  target_user_id  bigint REFERENCES users ON DELETE CASCADE,
  report_id       bigint REFERENCES reports ON DELETE SET NULL,
  message         text CHECK (length(message) <= 500),
  created_at      timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT moderation_actions_target CHECK (
    (action IN ('hide_listing','show_listing') AND listing_id IS NOT NULL AND target_user_id IS NULL) OR
    (action IN ('block_user','unblock_user') AND target_user_id IS NOT NULL AND listing_id IS NULL))
);
CREATE INDEX moderation_actions_listing_idx ON moderation_actions (listing_id);
CREATE INDEX moderation_actions_user_idx ON moderation_actions (target_user_id);

-- ============ Search records ============
CREATE TABLE search_sessions (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      bigint REFERENCES users ON DELETE SET NULL,
  device_type  text NOT NULL CONSTRAINT search_sessions_device_check CHECK (device_type IN ('desktop','tablet','mobile')),
  started_at   timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX search_sessions_user_idx ON search_sessions (user_id);
CREATE TABLE search_events (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  session_id      uuid NOT NULL REFERENCES search_sessions ON DELETE CASCADE,
  refines_id      bigint REFERENCES search_events ON DELETE SET NULL,
  method          text NOT NULL CONSTRAINT search_events_method_check CHECK (method IN ('keyword','visual')),
  query_text      text CHECK (length(btrim(query_text)) BETWEEN 1 AND 200),
  photo_source    text CONSTRAINT search_events_source_check CHECK (photo_source IN ('camera','upload')),
  model_id        smallint REFERENCES embedding_models ON DELETE RESTRICT,
  min_price_npr   integer CHECK (min_price_npr >= 0),
  max_price_npr   integer CHECK (max_price_npr >= 0),
  sort_by         text NOT NULL DEFAULT 'relevance' CONSTRAINT search_events_sort_check CHECK (sort_by IN ('relevance','newest','price_low','price_high')),
  searched_at     timestamptz NOT NULL DEFAULT now(),
  processing_ms   integer CHECK (processing_ms >= 0),
  result_count    integer CHECK (result_count >= 0),
  outcome         text NOT NULL DEFAULT 'processing' CONSTRAINT search_events_outcome_check CHECK (outcome IN ('processing','results','no_results','failed','cancelled')),
  failure_reason  text CONSTRAINT search_events_failure_check CHECK (failure_reason IN ('camera_blocked','no_camera','unreadable_file','wrong_file_type','file_too_large','processing_error')),
  CONSTRAINT search_events_method_fields CHECK (
    (method = 'keyword' AND query_text IS NOT NULL AND photo_source IS NULL AND model_id IS NULL) OR
    (method = 'visual'  AND query_text IS NULL AND photo_source IS NOT NULL)),
  CONSTRAINT search_events_price_range CHECK (min_price_npr <= max_price_npr),
  CONSTRAINT search_events_outcome_fields CHECK (
    (outcome = 'results' AND result_count > 0 AND processing_ms IS NOT NULL) OR
    (outcome = 'no_results' AND result_count = 0 AND processing_ms IS NOT NULL) OR
    (outcome IN ('processing','failed','cancelled') AND result_count IS NULL)),
  CONSTRAINT search_events_model_known CHECK (method = 'keyword' OR outcome NOT IN ('results','no_results') OR model_id IS NOT NULL),
  CONSTRAINT search_events_failure_fields CHECK ((outcome = 'failed') = (failure_reason IS NOT NULL))
);
CREATE INDEX search_events_session_idx ON search_events (session_id, searched_at);
CREATE INDEX search_events_refines_idx ON search_events (refines_id) WHERE refines_id IS NOT NULL;
CREATE INDEX search_events_method_idx  ON search_events (method, searched_at);
CREATE TABLE search_event_filters (
  id               bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  search_event_id  bigint NOT NULL REFERENCES search_events ON DELETE CASCADE,
  category_id      bigint REFERENCES categories ON DELETE CASCADE,
  size             text,
  condition        text CONSTRAINT search_event_filters_condition_check CHECK (condition IN ('like_new','good','worn')),
  CONSTRAINT search_event_filters_one_value CHECK (num_nonnulls(category_id, size, condition) = 1),
  UNIQUE NULLS NOT DISTINCT (search_event_id, category_id, size, condition)
);
CREATE TABLE search_result_items (
  search_event_id  bigint NOT NULL REFERENCES search_events ON DELETE CASCADE,
  rank             smallint NOT NULL CHECK (rank >= 1),
  listing_id       bigint NOT NULL REFERENCES listings ON DELETE CASCADE,
  distance         real,
  opened_at        timestamptz,
  PRIMARY KEY (search_event_id, rank),
  UNIQUE (search_event_id, listing_id)
);
CREATE INDEX search_result_items_listing_idx ON search_result_items (listing_id);

-- ============ Research ============
CREATE TABLE research.query_images (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code          text NOT NULL UNIQUE CHECK (code ~ '^Q[0-9]{3}$'),
  file_path     text NOT NULL UNIQUE,
  image_type    text NOT NULL CONSTRAINT query_images_type_check CHECK (image_type IN ('camera_photo','screenshot')),
  lighting_note text,
  created_at    timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE research.experiment_runs (
  id                  bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  query_image_id      bigint NOT NULL REFERENCES research.query_images ON DELETE CASCADE,
  method              text NOT NULL CONSTRAINT experiment_runs_method_check CHECK (method IN ('keyword','visual')),
  volunteer_code      text CHECK (volunteer_code ~ '^V[0-9]+$'),
  query_text          text CHECK (length(btrim(query_text)) BETWEEN 1 AND 200),
  model_id            smallint REFERENCES public.embedding_models ON DELETE RESTRICT,
  processing_ms       integer CHECK (processing_ms >= 0),
  run_at              timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT experiment_runs_method_fields CHECK (
    (method = 'keyword' AND num_nonnulls(volunteer_code, query_text) = 2 AND model_id IS NULL) OR
    (method = 'visual' AND num_nonnulls(volunteer_code, query_text) = 0 AND model_id IS NOT NULL)),
  UNIQUE NULLS NOT DISTINCT (query_image_id, volunteer_code, model_id)
);
CREATE TABLE research.experiment_results (
  run_id      bigint NOT NULL REFERENCES research.experiment_runs ON DELETE CASCADE,
  rank        smallint NOT NULL CHECK (rank BETWEEN 1 AND 10),
  listing_id  bigint NOT NULL REFERENCES public.listings ON DELETE RESTRICT,
  PRIMARY KEY (run_id, rank),
  UNIQUE (run_id, listing_id)
);
CREATE TABLE research.relevance_judgements (
  query_image_id  bigint NOT NULL REFERENCES research.query_images ON DELETE CASCADE,
  listing_id      bigint NOT NULL REFERENCES public.listings ON DELETE RESTRICT,
  judge_code      text NOT NULL CONSTRAINT relevance_judge_check CHECK (judge_code IN ('J1','J2','AGREED')),
  is_relevant     boolean NOT NULL,
  judged_at       timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (query_image_id, listing_id, judge_code)
);
CREATE TABLE research.participants (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code          text NOT NULL UNIQUE CHECK (code ~ '^P[0-9]{2,3}$'),
  first_method  text NOT NULL CONSTRAINT participants_first_method_check CHECK (first_method IN ('keyword','visual')),
  consented_on  date NOT NULL
);
CREATE TABLE research.study_tasks (
  id                 bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  participant_id     bigint NOT NULL REFERENCES research.participants ON DELETE CASCADE,
  task_number        smallint NOT NULL CHECK (task_number BETWEEN 1 AND 6),
  method             text NOT NULL CONSTRAINT study_tasks_method_check CHECK (method IN ('keyword','visual')),
  query_image_id     bigint NOT NULL REFERENCES research.query_images ON DELETE RESTRICT,
  search_session_id  uuid UNIQUE REFERENCES public.search_sessions ON DELETE SET NULL,
  started_at         timestamptz,
  ended_at           timestamptz,
  relevance_rating   smallint CHECK (relevance_rating BETWEEN 1 AND 5),
  UNIQUE (participant_id, task_number),
  UNIQUE (participant_id, query_image_id),
  CONSTRAINT study_tasks_time_order CHECK (ended_at >= started_at)
);
CREATE TABLE research.sus_responses (
  participant_id  bigint NOT NULL REFERENCES research.participants ON DELETE CASCADE,
  method          text NOT NULL CONSTRAINT sus_responses_method_check CHECK (method IN ('keyword','visual')),
  q1  smallint NOT NULL CHECK (q1  BETWEEN 1 AND 5),
  q2  smallint NOT NULL CHECK (q2  BETWEEN 1 AND 5),
  q3  smallint NOT NULL CHECK (q3  BETWEEN 1 AND 5),
  q4  smallint NOT NULL CHECK (q4  BETWEEN 1 AND 5),
  q5  smallint NOT NULL CHECK (q5  BETWEEN 1 AND 5),
  q6  smallint NOT NULL CHECK (q6  BETWEEN 1 AND 5),
  q7  smallint NOT NULL CHECK (q7  BETWEEN 1 AND 5),
  q8  smallint NOT NULL CHECK (q8  BETWEEN 1 AND 5),
  q9  smallint NOT NULL CHECK (q9  BETWEEN 1 AND 5),
  q10 smallint NOT NULL CHECK (q10 BETWEEN 1 AND 5),
  PRIMARY KEY (participant_id, method)
);

-- ============ Rules ============
CREATE FUNCTION max_listing_photos() RETURNS integer LANGUAGE sql IMMUTABLE AS $$ SELECT 8 $$;  -- change the photo limit here
CREATE FUNCTION touch_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN NEW.updated_at := now(); RETURN NEW; END $$;
CREATE TRIGGER users_touch BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE TRIGGER categories_touch BEFORE UPDATE ON categories FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE TRIGGER listings_touch BEFORE UPDATE ON listings FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE FUNCTION set_search_document() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  NEW.search_document :=
    setweight(to_tsvector('english', NEW.title), 'A') ||
    setweight(to_tsvector('english', concat_ws(' ', (SELECT name FROM categories WHERE id = NEW.category_id), NEW.colour, NEW.brand)), 'B') ||
    setweight(to_tsvector('english', NEW.description), 'C');
  RETURN NEW; END $$;
CREATE TRIGGER listings_search_document BEFORE INSERT OR UPDATE OF title, description, category_id, colour, brand ON listings
  FOR EACH ROW EXECUTE FUNCTION set_search_document();
CREATE FUNCTION refresh_category_listings() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  UPDATE listings SET category_id = category_id WHERE category_id = NEW.id; RETURN NULL; END $$;
CREATE TRIGGER categories_renamed AFTER UPDATE OF name ON categories FOR EACH ROW WHEN (OLD.name::text IS DISTINCT FROM NEW.name::text) EXECUTE FUNCTION refresh_category_listings();
CREATE FUNCTION require_role() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE who bigint := (to_jsonb(NEW) ->> TG_ARGV[0])::bigint; BEGIN
  IF who IS NOT NULL AND NOT EXISTS (SELECT 1 FROM users WHERE id = who AND role = TG_ARGV[1]) THEN
    RAISE EXCEPTION '%.% must be an account with the role %', TG_TABLE_NAME, TG_ARGV[0], TG_ARGV[1] USING ERRCODE = 'check_violation';
  END IF; RETURN NEW; END $$;
CREATE TRIGGER listings_seller_role BEFORE INSERT OR UPDATE OF seller_id ON listings FOR EACH ROW EXECUTE FUNCTION require_role('seller_id','user');
CREATE TRIGGER moderation_admin_role BEFORE INSERT ON moderation_actions FOR EACH ROW EXECUTE FUNCTION require_role('admin_id','admin');
CREATE TRIGGER reports_admin_role BEFORE INSERT OR UPDATE OF resolved_by ON reports FOR EACH ROW EXECUTE FUNCTION require_role('resolved_by','admin');
CREATE FUNCTION check_photo_limit() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  PERFORM 1 FROM listings WHERE id = NEW.listing_id FOR UPDATE;
  IF (SELECT count(*) FROM listing_images WHERE listing_id = NEW.listing_id) >= max_listing_photos() THEN
    RAISE EXCEPTION 'A listing can have at most % photos', max_listing_photos() USING ERRCODE = 'check_violation'; END IF;
  RETURN NEW; END $$;
CREATE TRIGGER listing_images_limit BEFORE INSERT ON listing_images FOR EACH ROW EXECUTE FUNCTION check_photo_limit();
CREATE FUNCTION check_has_photo() RETURNS trigger LANGUAGE plpgsql AS $$ DECLARE l bigint; BEGIN
  IF TG_TABLE_NAME = 'listings' THEN l := NEW.id; ELSE l := OLD.listing_id; END IF;
  IF EXISTS (SELECT 1 FROM listings WHERE id = l AND deleted_at IS NULL) AND NOT EXISTS (SELECT 1 FROM listing_images WHERE listing_id = l) THEN
    RAISE EXCEPTION 'Listing % needs at least one photo', l USING ERRCODE = 'check_violation'; END IF;
  RETURN NULL; END $$;
CREATE CONSTRAINT TRIGGER listings_need_photo AFTER INSERT ON listings DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_has_photo();
CREATE CONSTRAINT TRIGGER listing_images_keep_one AFTER DELETE ON listing_images DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION check_has_photo();
-- What shoppers can see. Browsing, word search and photo search all read this view, so they share one catalogue.
CREATE VIEW visible_listings AS
  SELECT l.* FROM listings l JOIN users u ON u.id = l.seller_id
  WHERE l.status = 'available' AND l.hidden_at IS NULL AND l.deleted_at IS NULL AND u.status = 'active';
CREATE FUNCTION apply_moderation() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  IF NEW.action = 'hide_listing' THEN UPDATE listings SET hidden_at = now() WHERE id = NEW.listing_id;
  ELSIF NEW.action = 'show_listing' THEN UPDATE listings SET hidden_at = NULL WHERE id = NEW.listing_id;
  ELSE
    IF (SELECT role FROM users WHERE id = NEW.target_user_id) = 'admin' THEN RAISE EXCEPTION 'An admin account cannot be blocked here' USING ERRCODE = 'check_violation'; END IF;
    UPDATE users SET status = CASE NEW.action WHEN 'block_user' THEN 'blocked' ELSE 'active' END WHERE id = NEW.target_user_id AND status <> 'deleted';
    UPDATE users SET session_version = session_version + 1 WHERE id = NEW.target_user_id AND NEW.action = 'block_user';
  END IF; RETURN NULL; END $$;
CREATE TRIGGER moderation_apply AFTER INSERT ON moderation_actions FOR EACH ROW EXECUTE FUNCTION apply_moderation();
CREATE OR REPLACE FUNCTION close_account(p_user bigint) RETURNS void LANGUAGE plpgsql AS $$ BEGIN
  UPDATE listings SET deleted_at = now() WHERE seller_id = p_user AND deleted_at IS NULL;
  UPDATE search_sessions SET user_id = NULL WHERE user_id = p_user; DELETE FROM user_tokens WHERE user_id = p_user;
  UPDATE users SET email = 'deleted-' || p_user || '@deleted.invalid', password_hash = '', status = 'deleted', email_verified_at = NULL, session_version = session_version + 1,
    full_name = 'Deleted user', phone = NULL, area = NULL, photo_path = NULL, store_name = NULL, store_about = NULL, store_area = NULL WHERE id = p_user; END $$;
CREATE FUNCTION research.withdraw_participant(p_code text) RETURNS void LANGUAGE plpgsql AS $$ DECLARE s uuid[]; BEGIN
  SELECT array_agg(t.search_session_id) INTO s FROM research.study_tasks t JOIN research.participants p ON p.id = t.participant_id WHERE p.code = p_code;
  DELETE FROM research.participants WHERE code = p_code;
  DELETE FROM public.search_sessions WHERE id = ANY (s); END $$;
CREATE FUNCTION research.keep_study_anonymous() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  IF (SELECT user_id FROM public.search_sessions WHERE id = NEW.search_session_id) IS NOT NULL THEN
    RAISE EXCEPTION 'Use a logged-out search session for the study' USING ERRCODE = 'check_violation'; END IF; RETURN NEW; END $$;
CREATE TRIGGER study_tasks_anonymous BEFORE INSERT OR UPDATE OF search_session_id ON research.study_tasks FOR EACH ROW EXECUTE FUNCTION research.keep_study_anonymous();
CREATE FUNCTION keep_study_session_anonymous() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  IF EXISTS (SELECT 1 FROM research.study_tasks WHERE search_session_id = NEW.id) THEN
    RAISE EXCEPTION 'This session belongs to the study and must stay anonymous' USING ERRCODE = 'check_violation'; END IF; RETURN NEW; END $$;
CREATE TRIGGER search_sessions_anonymous BEFORE UPDATE OF user_id ON search_sessions FOR EACH ROW WHEN (NEW.user_id IS NOT NULL) EXECUTE FUNCTION keep_study_session_anonymous();

-- ============ Views for the analytics and evaluation pages ============
-- ============ Views for the analytics and evaluation pages ============
CREATE VIEW search_summary AS
  SELECT e.method, count(*) FILTER (WHERE e.refines_id IS NULL) AS searches, count(e.refines_id) AS filter_changes, avg(e.processing_ms) AS avg_processing_ms, avg(e.result_count) AS avg_results,
         count(*) FILTER (WHERE e.outcome = 'no_results') AS no_result_searches,
         count(*) FILTER (WHERE f.first_rank IS NOT NULL) AS searches_with_opened_listing,
         percentile_cont(0.5) WITHIN GROUP (ORDER BY f.first_rank) AS median_first_opened_rank
  FROM search_events e LEFT JOIN LATERAL (SELECT rank AS first_rank FROM search_result_items r WHERE r.search_event_id = e.id AND opened_at IS NOT NULL ORDER BY opened_at LIMIT 1) f ON true
  WHERE e.outcome IN ('results','no_results') GROUP BY e.method;
-- The agreed mark wins. Without one, both judges must have given the same mark.
CREATE VIEW research.final_relevance AS
  SELECT query_image_id, listing_id,
    coalesce(bool_or(is_relevant) FILTER (WHERE judge_code = 'AGREED'),
             CASE WHEN count(*) FILTER (WHERE judge_code IN ('J1','J2')) = 2 AND bool_and(is_relevant) = bool_or(is_relevant) THEN bool_and(is_relevant) END) AS is_relevant
  FROM research.relevance_judgements GROUP BY query_image_id, listing_id;
-- Scores for each query. They stay empty until every top 10 result has a final mark.
CREATE VIEW research.run_scores AS
  SELECT r.id AS run_id, r.query_image_id, r.method, r.model_id, r.volunteer_code,
    CASE WHEN s.unjudged = 0 THEN s.top5 / 5.0 END AS precision_at_5,
    CASE WHEN s.unjudged = 0 THEN s.top10 / 10.0 END AS precision_at_10,
    CASE WHEN s.unjudged = 0 THEN coalesce(1.0 / s.first_relevant, 0) END AS reciprocal_rank
  FROM research.experiment_runs r CROSS JOIN LATERAL (
    SELECT count(*) FILTER (WHERE f.is_relevant AND x.rank <= 5) AS top5, count(*) FILTER (WHERE f.is_relevant) AS top10,
           min(x.rank) FILTER (WHERE f.is_relevant) AS first_relevant, count(*) FILTER (WHERE f.is_relevant IS NULL) AS unjudged
    FROM research.experiment_results x LEFT JOIN research.final_relevance f ON f.query_image_id = r.query_image_id AND f.listing_id = x.listing_id
    WHERE x.run_id = r.id) s;
CREATE VIEW research.offline_summary AS
  SELECT method, model_id, count(precision_at_10) AS scored_queries, avg(precision_at_5) AS precision_at_5, avg(precision_at_10) AS precision_at_10, avg(reciprocal_rank) AS mean_reciprocal_rank
  FROM research.run_scores GROUP BY method, model_id;
-- A task succeeds if a relevant listing was opened within three minutes of the start.
CREATE VIEW research.task_results AS
  SELECT t.id AS task_id, p.code AS participant, t.task_number, t.method, t.relevance_rating,
    (SELECT count(*) FROM search_events e WHERE e.session_id = t.search_session_id AND e.refines_id IS NULL) AS searches,
    (SELECT count(e.refines_id) FROM search_events e WHERE e.session_id = t.search_session_id) AS filter_changes,
    o.success_at IS NOT NULL AS succeeded, extract(epoch FROM coalesce(o.success_at, t.ended_at) - t.started_at) AS seconds
  FROM research.study_tasks t JOIN research.participants p ON p.id = t.participant_id
  LEFT JOIN LATERAL (SELECT min(r.opened_at) AS success_at FROM search_events e JOIN search_result_items r ON r.search_event_id = e.id
    JOIN research.final_relevance f ON f.listing_id = r.listing_id AND f.query_image_id = t.query_image_id AND f.is_relevant
    WHERE e.session_id = t.search_session_id AND e.method = t.method AND r.opened_at BETWEEN t.started_at AND t.started_at + interval '3 minutes') o ON true;
CREATE VIEW research.sus_scores AS
  SELECT p.code AS participant, s.method, ((q1+q3+q5+q7+q9 - 5) + (25 - q2-q4-q6-q8-q10)) * 2.5 AS sus_score
  FROM research.sus_responses s JOIN research.participants p ON p.id = s.participant_id;

-- ============ Permissions ============
DO $$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'snapthrift_app') THEN CREATE ROLE snapthrift_app NOLOGIN; END IF; END $$;
GRANT USAGE ON SCHEMA public, research TO snapthrift_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public, research TO snapthrift_app;
REVOKE INSERT, UPDATE ON users FROM snapthrift_app;
GRANT INSERT (email, password_hash, full_name, phone, area, photo_path, store_name, store_about, store_area), UPDATE (email, password_hash, status, email_verified_at, session_version, updated_at, full_name, phone, area, photo_path, store_name, store_about, store_area) ON users TO snapthrift_app;
REVOKE UPDATE, DELETE ON moderation_actions FROM snapthrift_app;
INSERT INTO categories (name, sort_order) VALUES ('Jackets',1),('Shirts',2),('Knitwear',3),('Dresses',4),('Skirts',5),('Trousers',6),('Shoes',7);
COMMIT;
