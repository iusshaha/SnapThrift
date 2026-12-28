-- SnapThrift, smaller version. Step 3 of 3: saved addresses, listing history and notifications, 3 tables.
-- Addresses and history come only from the design brief. Notifications are a Could have feature. Run after step 2.
BEGIN;
CREATE TABLE addresses (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  label       text NOT NULL CHECK (length(label) BETWEEN 1 AND 40),
  district    text NOT NULL,
  area        text NOT NULL,
  landmark    text,
  is_main     boolean NOT NULL DEFAULT false,
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX addresses_user_idx ON addresses (user_id);
CREATE UNIQUE INDEX addresses_one_main_idx ON addresses (user_id) WHERE is_main;
CREATE TABLE listing_history (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  listing_id  bigint NOT NULL REFERENCES listings ON DELETE CASCADE,
  changed_by  bigint REFERENCES users ON DELETE SET NULL,
  old_status  text,
  new_status  text,
  old_price   integer,
  new_price   integer,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT listing_history_has_change CHECK (new_status IS NOT NULL OR new_price IS NOT NULL)
);
CREATE INDEX listing_history_listing_idx ON listing_history (listing_id, created_at);
CREATE TABLE notifications (
  id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  type        text NOT NULL CONSTRAINT notifications_type_check CHECK (type IN ('order_placed','order_completed','order_cancelled','saved_item_sold','listing_hidden','listing_shown')),
  order_id    bigint REFERENCES orders ON DELETE CASCADE,
  listing_id  bigint REFERENCES listings ON DELETE CASCADE,
  read_at     timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT notifications_subject CHECK (num_nonnulls(order_id, listing_id) = 1)
);
CREATE INDEX notifications_user_idx ON notifications (user_id, created_at DESC);

CREATE TRIGGER addresses_touch BEFORE UPDATE ON addresses FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE FUNCTION acting_user() RETURNS bigint LANGUAGE sql STABLE AS $$ SELECT nullif(current_setting('app.user_id', true), '')::bigint $$;
CREATE FUNCTION log_listing_change() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO listing_history (listing_id, changed_by, new_status, new_price) VALUES (NEW.id, coalesce(acting_user(), NEW.seller_id), NEW.status, NEW.price_npr);
  ELSE
    INSERT INTO listing_history (listing_id, changed_by, old_status, new_status, old_price, new_price)
    VALUES (NEW.id, acting_user(), CASE WHEN OLD.status <> NEW.status THEN OLD.status END, CASE WHEN OLD.status <> NEW.status THEN NEW.status END,
            CASE WHEN OLD.price_npr <> NEW.price_npr THEN OLD.price_npr END, CASE WHEN OLD.price_npr <> NEW.price_npr THEN NEW.price_npr END);
  END IF; RETURN NULL; END $$;
CREATE TRIGGER listings_log_insert AFTER INSERT ON listings FOR EACH ROW EXECUTE FUNCTION log_listing_change();
CREATE TRIGGER listings_log_update AFTER UPDATE OF status, price_npr ON listings FOR EACH ROW
  WHEN (OLD.status IS DISTINCT FROM NEW.status OR OLD.price_npr IS DISTINCT FROM NEW.price_npr) EXECUTE FUNCTION log_listing_change();
CREATE OR REPLACE FUNCTION close_account(p_user bigint) RETURNS void LANGUAGE plpgsql AS $$ BEGIN
  IF EXISTS (SELECT 1 FROM orders WHERE status = 'placed' AND p_user IN (buyer_id, seller_id)) THEN
    RAISE EXCEPTION 'Complete or cancel the open orders first' USING ERRCODE = 'check_violation'; END IF;
  UPDATE listings SET deleted_at = now() WHERE seller_id = p_user AND deleted_at IS NULL;
  UPDATE search_sessions SET user_id = NULL WHERE user_id = p_user; DELETE FROM user_tokens WHERE user_id = p_user;
  UPDATE orders SET buyer_name = 'Deleted user', buyer_phone = '-', buyer_district = '-', buyer_area = '-', buyer_landmark = NULL WHERE buyer_id = p_user;
  DELETE FROM wishlist_items WHERE user_id = p_user; DELETE FROM cart_items WHERE user_id = p_user;
  DELETE FROM addresses WHERE user_id = p_user; DELETE FROM notifications WHERE user_id = p_user;
  UPDATE users SET email = 'deleted-' || p_user || '@deleted.invalid', password_hash = '', status = 'deleted', email_verified_at = NULL, session_version = session_version + 1,
    full_name = 'Deleted user', phone = NULL, area = NULL, photo_path = NULL, store_name = NULL, store_about = NULL, store_area = NULL WHERE id = p_user; END $$;

GRANT SELECT, INSERT, UPDATE, DELETE ON addresses, listing_history, notifications TO snapthrift_app;
REVOKE UPDATE, DELETE ON listing_history FROM snapthrift_app;
COMMIT;
