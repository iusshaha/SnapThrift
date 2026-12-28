-- Rule checks for the smaller version. Run it after step 1, 2 or 3: it checks whatever is installed.
-- All data is made up and undone at the end.
-- Run as the database owner:  psql -d snapthrift -v ON_ERROR_STOP=1 -f 04_tests.sql
SELECT to_regclass('orders') IS NOT NULL AS shop, to_regclass('listing_history') IS NOT NULL AS extras \gset
BEGIN;
CREATE TEMP TABLE test_log (n int GENERATED ALWAYS AS IDENTITY, test text, passed boolean);
GRANT ALL ON test_log TO snapthrift_app;
CREATE FUNCTION pg_temp.refuses(label text, sql text, expected text DEFAULT '') RETURNS void LANGUAGE plpgsql AS $$ BEGIN
  BEGIN EXECUTE sql; SET CONSTRAINTS ALL IMMEDIATE; RAISE EXCEPTION USING ERRCODE = 'ZZ001';
  EXCEPTION WHEN SQLSTATE 'ZZ001' THEN INSERT INTO test_log (test, passed) VALUES (label, false);
    WHEN OTHERS THEN INSERT INTO test_log (test, passed) VALUES (label || CASE WHEN position(expected IN SQLERRM) = 0 THEN ' [other error: ' || SQLERRM || ']' ELSE '' END, position(expected IN SQLERRM) > 0); END; END $$;
CREATE FUNCTION pg_temp.is_true(label text, ok boolean) RETURNS void LANGUAGE sql AS $$ INSERT INTO test_log (test, passed) VALUES (label, coalesce(ok, false)) $$;
CREATE FUNCTION pg_temp.new_user(e text, n text) RETURNS bigint LANGUAGE sql AS $$ INSERT INTO users (email, password_hash, full_name, phone) VALUES (e, 'x', n, '9800000000') RETURNING id $$;
CREATE FUNCTION pg_temp.new_listing(s bigint, t text, p int) RETURNS bigint LANGUAGE plpgsql AS $$ DECLARE l bigint; BEGIN
  INSERT INTO listings (seller_id, category_id, size, colour, title, description, condition, price_npr)
  VALUES (s, (SELECT id FROM categories WHERE name = 'Jackets'), 'M', 'Olive', t, 'Test item', 'good', p) RETURNING id INTO l;
  INSERT INTO listing_images (listing_id, position, file_path, content_type, size_bytes, width, height) VALUES (l, 1, 'test/' || l || '/1.jpg', 'image/jpeg', 1000, 800, 1000); RETURN l; END $$;
SELECT pg_temp.new_user('sita@example.com','Sita Sample') AS sita, pg_temp.new_user('riya@example.com','Riya Sample') AS riya, pg_temp.new_user('bikash@example.com','Bikash Sample') AS bikash, pg_temp.new_user('anil@example.com','Anil Sample') AS anil, pg_temp.new_user('admin@example.com','Admin Sample') AS boss \gset
UPDATE users SET role = 'admin' WHERE id = :boss;
SELECT pg_temp.new_listing(:riya,'Tan bomber jacket',2400) AS l1, pg_temp.new_listing(:riya,'Denim shirt',1450) AS l2, pg_temp.new_listing(:bikash,'Biker jacket',3000) AS l3, pg_temp.new_listing(:sita,'Olive jacket',2000) AS own, pg_temp.new_listing(:bikash,'Grey coat',1000) AS l5 \gset
SET CONSTRAINTS ALL IMMEDIATE; SET CONSTRAINTS ALL DEFERRED;

-- Accounts and admin access
SELECT pg_temp.refuses('Two accounts cannot share an email, even with other capitals', $$INSERT INTO users (email,password_hash,full_name) VALUES ('SITA@example.com','x','S')$$, 'users_email_key');
\if :extras
INSERT INTO addresses (user_id, label, district, area, is_main) VALUES (:sita,'Home','Lalitpur','Jhamsikhel, Ward 3',true);
SELECT pg_temp.refuses('A user can have only one main address', format($$INSERT INTO addresses (user_id,label,district,area,is_main) VALUES (%s,'College','Kathmandu','Naxal',true)$$, :sita), 'addresses_one_main_idx');
\endif
SELECT pg_temp.refuses('An admin account cannot sell', format($$SELECT pg_temp.new_listing(%s,'x',1)$$, :boss), 'role user');
\if :shop
SELECT pg_temp.refuses('An admin account cannot use a cart', format($$INSERT INTO cart_items VALUES (%s,%s)$$, :boss, :l1), 'role user');
\endif
SELECT pg_temp.refuses('An ordinary account cannot moderate', format($$INSERT INTO moderation_actions (admin_id,action,listing_id) VALUES (%s,'hide_listing',%s)$$, :sita, :l1), 'role admin');
SET LOCAL ROLE snapthrift_app;
SELECT pg_temp.refuses('The API login cannot make an account an admin', format($$UPDATE users SET role = 'admin' WHERE id = %s$$, :sita), 'permission denied');
SELECT pg_temp.refuses('The API login cannot create an admin', $$INSERT INTO users (email,password_hash,full_name,role) VALUES ('new@example.com','x','N','admin')$$, 'permission denied');
\if :extras
SELECT pg_temp.refuses('The API login cannot rewrite listing history', $$DELETE FROM listing_history$$, 'permission denied');
\endif
RESET ROLE;

-- Listings
SELECT pg_temp.refuses('A price must be above 0', format($$SELECT pg_temp.new_listing(%s,'x',0)$$, :riya), 'price_npr');
SELECT pg_temp.refuses('A listing needs at least one photo', format($$DELETE FROM listing_images WHERE listing_id = %s$$, :l5), 'at least one photo');
INSERT INTO listing_images (listing_id, position, file_path, content_type, size_bytes, width, height) SELECT :l5, g, 'test/x' || g, 'image/webp', 5, 1, 1 FROM generate_series(2,8) g;
SELECT pg_temp.refuses('A ninth photo is refused', format($$INSERT INTO listing_images (listing_id,position,file_path,content_type,size_bytes,width,height) VALUES (%s,9,'test/x9','image/webp',5,1,1)$$, :l5), 'at most 8');
CREATE OR REPLACE FUNCTION max_listing_photos() RETURNS integer LANGUAGE sql IMMUTABLE AS $$ SELECT 9 $$;
INSERT INTO listing_images (listing_id, position, file_path, content_type, size_bytes, width, height) VALUES (:l5, 9, 'test/x9', 'image/webp', 5, 1, 1);
SELECT pg_temp.is_true('Changing one number allows a ninth photo', (SELECT count(*) = 9 FROM listing_images WHERE listing_id = :l5));
SELECT pg_temp.refuses('A photo over 10 MB is refused', format($$INSERT INTO listing_images (listing_id,position,file_path,content_type,size_bytes,width,height) VALUES (%s,2,'test/big','image/png',10485761,1,1)$$, :l1), 'listing_images_size_check');
SELECT pg_temp.refuses('A PDF is refused as a photo', format($$INSERT INTO listing_images (listing_id,position,file_path,content_type,size_bytes,width,height) VALUES (%s,2,'test/pdf','application/pdf',5,1,1)$$, :l1), 'listing_images_type_check');
UPDATE listing_images SET position = 10 - position WHERE listing_id = :l5;
SELECT pg_temp.is_true('Photos can be put in a new order in one step', (SELECT position = 1 FROM listing_images WHERE file_path = 'test/x9'));
UPDATE listings SET price_npr = 900 WHERE id = :l5;
\if :extras
SELECT pg_temp.is_true('A price change is kept in the history', EXISTS (SELECT 1 FROM listing_history WHERE listing_id = :l5 AND old_price = 1000 AND new_price = 900));
\endif
INSERT INTO categories (name) VALUES ('Bags');
SELECT pg_temp.refuses('A category with listings cannot be deleted', $$DELETE FROM categories WHERE name = 'jackets'$$, 'violates foreign key');
DELETE FROM categories WHERE name = 'Bags';
SELECT pg_temp.is_true('A category can be added, and deleted while empty', NOT EXISTS (SELECT 1 FROM categories WHERE name = 'Bags'));
UPDATE categories SET name = 'Outerwear' WHERE name = 'Jackets';
SELECT pg_temp.is_true('Word search finds a listing by its renamed category', EXISTS (SELECT 1 FROM listings WHERE id = :l1 AND search_document @@ websearch_to_tsquery('english','outerwear olive')));
UPDATE categories SET name = 'Jackets' WHERE name = 'Outerwear';

-- Orders
\if :shop
INSERT INTO cart_items VALUES (:sita,:l1),(:sita,:l3),(:anil,:l1);
SELECT count(*) AS orders_made FROM place_orders(:sita,'Sita Sample','9800000000','Lalitpur','Jhamsikhel, Ward 3') \gset
SELECT pg_temp.is_true('One checkout with two sellers makes two orders', :orders_made = 2 AND (SELECT count(DISTINCT checkout_ref) = 1 AND count(*) = 2 FROM orders WHERE buyer_id = :sita));
SELECT id AS o1 FROM orders WHERE seller_id = :riya \gset
SELECT id AS o2 FROM orders WHERE seller_id = :bikash \gset
SELECT pg_temp.is_true('Ordered items leave the shop and the cart is emptied', NOT EXISTS (SELECT 1 FROM visible_listings WHERE id IN (:l1,:l3)) AND NOT EXISTS (SELECT 1 FROM cart_items WHERE user_id = :sita));
SELECT pg_temp.refuses('A second buyer cannot order the same item', format($$SELECT * FROM place_orders(%s,'Anil','9800000000','Kathmandu','Naxal')$$, :anil), 'no longer available');
INSERT INTO cart_items VALUES (:sita,:own);
SELECT pg_temp.refuses('Nobody can order their own item', format($$SELECT * FROM place_orders(%s,'Sita','9800000000','Lalitpur','A')$$, :sita), 'orders_not_own_item');
UPDATE listings SET price_npr = 9999, title = 'Changed' WHERE id = :l1;
SELECT pg_temp.is_true('An order keeps the price and title from when it was placed', (SELECT price_npr = 2400 AND title = 'Tan bomber jacket' FROM order_items WHERE listing_id = :l1));
SELECT pg_temp.refuses('A seller cannot put an ordered item back on sale', format($$UPDATE listings SET status = 'available' WHERE id = %s$$, :l1), 'open order');
UPDATE orders SET status = 'cancelled', cancelled_at = now(), cancelled_by = :sita WHERE id = :o1;
SELECT pg_temp.is_true('Cancelling puts the item back on sale', EXISTS (SELECT 1 FROM visible_listings WHERE id = :l1));
UPDATE orders SET status = 'completed', completed_at = now() WHERE id = :o2;
SELECT pg_temp.is_true('Completing marks the item as sold', (SELECT status = 'sold' FROM listings WHERE id = :l3));
SELECT pg_temp.refuses('A completed order cannot be cancelled', format($$UPDATE orders SET status = 'cancelled', completed_at = NULL, cancelled_at = now() WHERE id = %s$$, :o2), 'already completed');

\endif

-- Reports and moderation
SELECT pg_temp.refuses('A report needs exactly one target', format($$INSERT INTO reports (reporter_id,listing_id,reported_user_id,reason) VALUES (%s,%s,%s,'other')$$, :anil, :l1, :riya), 'reports_one_target');
INSERT INTO moderation_actions (admin_id, action, listing_id, message) VALUES (:boss,'hide_listing',:l1,'Please correct the colour');
SELECT pg_temp.is_true('A hidden listing leaves the shop', NOT EXISTS (SELECT 1 FROM visible_listings WHERE id = :l1));
INSERT INTO moderation_actions (admin_id, action, listing_id) VALUES (:boss,'show_listing',:l1);
INSERT INTO moderation_actions (admin_id, action, target_user_id) VALUES (:boss,'block_user',:riya);
SELECT pg_temp.is_true('Blocking a user hides their listings and logs them out', NOT EXISTS (SELECT 1 FROM visible_listings WHERE seller_id = :riya) AND (SELECT session_version = 2 FROM users WHERE id = :riya));
INSERT INTO moderation_actions (admin_id, action, target_user_id) VALUES (:boss,'unblock_user',:riya);
SELECT pg_temp.is_true('Unblocking brings the listings back', EXISTS (SELECT 1 FROM visible_listings WHERE seller_id = :riya));

-- Searches
UPDATE listings SET status = 'sold', sold_at = now() WHERE id = :l3 AND status <> 'sold';
INSERT INTO embedding_models (name, version, is_active) VALUES ('test-model','0',true) RETURNING id AS model \gset
SELECT pg_temp.refuses('Only one image model can be active', $$INSERT INTO embedding_models (name,version,is_active) VALUES ('other','0',true)$$, 'one_active');
INSERT INTO visual_embeddings (listing_image_id, model_id, embedding) SELECT i.id, :model, array_fill(CASE WHEN i.listing_id = :l1 THEN 1.0 ELSE i.listing_id::real END::real, ARRAY[256])::real[] || array_fill(1.0::real, ARRAY[256]) FROM listing_images i;
INSERT INTO search_sessions (device_type) VALUES ('mobile') RETURNING id AS sess \gset
SELECT pg_temp.refuses('A photo search cannot carry typed words', format($$INSERT INTO search_events (session_id,method,query_text,photo_source) VALUES ('%s','visual','denim','camera')$$, :'sess'), 'search_events_method_fields');
INSERT INTO search_events (session_id, method, photo_source, model_id) VALUES (:'sess','visual','camera',:model) RETURNING id AS ev \gset
INSERT INTO search_result_items (search_event_id, rank, listing_id, distance)
  SELECT :ev, row_number() OVER (ORDER BY d, id), id, d FROM (SELECT v.id, min(e.embedding <=> array_fill(1.0::real, ARRAY[512])::vector) AS d FROM visible_listings v JOIN listing_images i ON i.listing_id = v.id JOIN visual_embeddings e ON e.listing_image_id = i.id AND e.model_id = :model GROUP BY v.id) x;
SELECT pg_temp.is_true('Photo search ranks the closest listing first, once, with sold items left out', (SELECT listing_id = :l1 FROM search_result_items WHERE search_event_id = :ev AND rank = 1) AND NOT EXISTS (SELECT 1 FROM search_result_items WHERE search_event_id = :ev AND listing_id = :l3));
UPDATE search_events SET outcome = 'results', processing_ms = 1200, result_count = (SELECT count(*) FROM search_result_items WHERE search_event_id = :ev) WHERE id = :ev;
INSERT INTO search_events (session_id, method, query_text, processing_ms, result_count, outcome) VALUES (:'sess','keyword','cargo pants',40,0,'no_results');
SELECT pg_temp.is_true('The records separate photo and word searches', (SELECT count(*) = 2 FROM search_summary) AND (SELECT no_result_searches = 1 FROM search_summary WHERE method = 'keyword'));

INSERT INTO search_events (session_id, method, query_text, refines_id, processing_ms, result_count, outcome) SELECT session_id, method, query_text, id, 30, 0, 'no_results' FROM search_events WHERE query_text = 'cargo pants';
SELECT pg_temp.is_true('Changing a filter is counted apart from a new search', (SELECT searches = 1 AND filter_changes = 1 FROM search_summary WHERE method = 'keyword'));

-- Evaluation
INSERT INTO research.query_images (code, file_path, image_type) VALUES ('Q001','q/1.jpg','camera_photo') RETURNING id AS q \gset
INSERT INTO research.query_images (code, file_path, image_type) VALUES ('Q002','q/2.jpg','screenshot') RETURNING id AS q2 \gset
SELECT pg_temp.refuses('A word search in the experiment needs the volunteer and the words', format($$INSERT INTO research.experiment_runs (query_image_id,method,volunteer_code) VALUES (%s,'keyword','V1')$$, :q), 'experiment_runs_method_fields');
INSERT INTO research.experiment_runs (query_image_id, method, volunteer_code, query_text) VALUES (:q2,'keyword','V1','olive jacket'),(:q2,'keyword','V2','green coat');
INSERT INTO research.experiment_runs (query_image_id, method, model_id) VALUES (:q,'visual',:model) RETURNING id AS run \gset
CREATE TEMP TABLE pool AS SELECT g AS rank, pg_temp.new_listing(:bikash, 'Pool ' || g, 100) AS id FROM generate_series(1,10) g;
INSERT INTO research.experiment_results SELECT :run, rank, id FROM pool;
INSERT INTO research.relevance_judgements (query_image_id, listing_id, judge_code, is_relevant) SELECT :q, id, 'J1', rank IN (2,3,7) FROM pool;
SELECT pg_temp.is_true('Scores stay empty until both judges have marked every result', (SELECT precision_at_5 IS NULL AND reciprocal_rank IS NULL FROM research.run_scores WHERE run_id = :run));
INSERT INTO research.relevance_judgements (query_image_id, listing_id, judge_code, is_relevant) SELECT :q, id, 'J2', rank IN (2,3) FROM pool;
SELECT pg_temp.is_true('Scores stay empty while the judges disagree', (SELECT precision_at_10 IS NULL FROM research.run_scores WHERE run_id = :run));
INSERT INTO research.relevance_judgements (query_image_id, listing_id, judge_code, is_relevant) SELECT :q, id, 'AGREED', true FROM pool WHERE rank = 7;
SELECT pg_temp.is_true('Relevant results at 2, 3 and 7 give P@5 0.4, P@10 0.3 and reciprocal rank 0.5', (SELECT precision_at_5 = 0.4 AND precision_at_10 = 0.3 AND reciprocal_rank = 0.5 FROM research.run_scores WHERE run_id = :run));
INSERT INTO research.participants (code, first_method, consented_on) VALUES ('P01','visual',current_date) RETURNING id AS p \gset
INSERT INTO search_sessions (user_id, device_type) VALUES (:sita,'desktop') RETURNING id AS named \gset
SELECT pg_temp.refuses('A study task cannot use a logged-in session', format($$INSERT INTO research.study_tasks (participant_id,task_number,method,query_image_id,search_session_id) VALUES (%s,1,'visual',%s,'%s')$$, :p, :q, :'named'), 'logged-out');
INSERT INTO research.study_tasks (participant_id, task_number, method, query_image_id, search_session_id, started_at, ended_at) VALUES (:p,1,'visual',:q,:'sess',now(),now() + interval '4 minutes') RETURNING id AS task \gset
SELECT pg_temp.refuses('A study session cannot be linked to an account later', format($$UPDATE search_sessions SET user_id = %s WHERE id = '%s'$$, :anil, :'sess'), 'stay anonymous');
INSERT INTO search_result_items (search_event_id, rank, listing_id, opened_at) SELECT :ev, 50, id, now() + interval '200 seconds' FROM pool WHERE rank = 2;
SELECT pg_temp.is_true('Opening a relevant item after three minutes is not a success', (SELECT NOT succeeded FROM research.task_results WHERE task_id = :task));
UPDATE search_result_items SET opened_at = now() + interval '95 seconds' WHERE search_event_id = :ev AND rank = 50;
SELECT pg_temp.is_true('Opening it after 95 seconds is a success in 95 seconds', (SELECT succeeded AND seconds = 95 FROM research.task_results WHERE task_id = :task));
INSERT INTO research.sus_responses VALUES (:p,'visual',5,1,5,1,5,1,5,1,5,1),(:p,'keyword',3,3,3,3,3,3,3,3,3,3);
SELECT pg_temp.is_true('SUS gives 100 for the best answers and 50 for all threes', (SELECT max(sus_score) = 100 AND min(sus_score) = 50 FROM research.sus_scores));
SELECT research.withdraw_participant('P01');
SELECT pg_temp.is_true('Withdrawing removes the participant, answers and searches', NOT EXISTS (SELECT 1 FROM research.sus_responses) AND NOT EXISTS (SELECT 1 FROM search_events WHERE id = :ev));

-- Closing an account
SELECT close_account(:sita);
SELECT pg_temp.is_true('Closing an account removes personal details', NOT EXISTS (SELECT 1 FROM users WHERE email = 'sita@example.com' OR full_name = 'Sita Sample'));
\if :shop
SELECT pg_temp.is_true('Closing an account keeps the orders without names', (SELECT count(*) = 2 AND bool_and(buyer_name = 'Deleted user') FROM orders WHERE buyer_id = :sita));
\endif
SELECT n, CASE WHEN passed THEN 'pass' ELSE 'FAIL' END AS result, test FROM test_log ORDER BY n;
SELECT count(*) AS tests, count(*) FILTER (WHERE passed) AS passed FROM test_log;
ROLLBACK;
