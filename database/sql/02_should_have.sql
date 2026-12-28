-- SnapThrift, smaller version. Step 2 of 3: wishlist, cart, simulated checkout and orders, 4 tables (Should have).
BEGIN;
CREATE TABLE wishlist_items (
  user_id     bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  listing_id  bigint NOT NULL REFERENCES listings ON DELETE CASCADE,
  created_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, listing_id)
);
CREATE INDEX wishlist_items_listing_idx ON wishlist_items (listing_id);
CREATE TABLE cart_items (
  user_id     bigint NOT NULL REFERENCES users ON DELETE CASCADE,
  listing_id  bigint NOT NULL REFERENCES listings ON DELETE CASCADE,
  created_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, listing_id)
);
CREATE INDEX cart_items_listing_idx ON cart_items (listing_id);
CREATE TABLE orders (
  id              bigint GENERATED ALWAYS AS IDENTITY (START WITH 1001) PRIMARY KEY,
  checkout_ref    uuid NOT NULL,
  buyer_id        bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  seller_id       bigint NOT NULL REFERENCES users ON DELETE RESTRICT,
  status          text NOT NULL DEFAULT 'placed' CONSTRAINT orders_status_check CHECK (status IN ('placed','completed','cancelled')),
  buyer_name      text NOT NULL,
  buyer_phone     text NOT NULL,
  buyer_district  text NOT NULL,
  buyer_area      text NOT NULL,
  buyer_landmark  text,
  completed_at    timestamptz,
  cancelled_at    timestamptz,
  cancelled_by    bigint REFERENCES users ON DELETE SET NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE (checkout_ref, seller_id),
  CONSTRAINT orders_not_own_item CHECK (buyer_id <> seller_id),
  CONSTRAINT orders_dates_check CHECK ((status = 'completed') = (completed_at IS NOT NULL) AND (status = 'cancelled') = (cancelled_at IS NOT NULL))
);
CREATE INDEX orders_buyer_idx  ON orders (buyer_id, created_at DESC);
CREATE INDEX orders_seller_idx ON orders (seller_id, status, created_at DESC);
CREATE TABLE order_items (
  order_id    bigint NOT NULL REFERENCES orders ON DELETE CASCADE,
  listing_id  bigint NOT NULL REFERENCES listings ON DELETE RESTRICT,
  title       text NOT NULL,
  size_label  text NOT NULL,
  condition   text NOT NULL,
  price_npr   integer NOT NULL CHECK (price_npr > 0),
  PRIMARY KEY (order_id, listing_id)
);
CREATE INDEX order_items_listing_idx ON order_items (listing_id);

CREATE TRIGGER orders_touch BEFORE UPDATE ON orders FOR EACH ROW EXECUTE FUNCTION touch_updated_at();
CREATE TRIGGER orders_buyer_role BEFORE INSERT ON orders FOR EACH ROW EXECUTE FUNCTION require_role('buyer_id','user');
CREATE TRIGGER cart_items_buyer_role BEFORE INSERT ON cart_items FOR EACH ROW EXECUTE FUNCTION require_role('user_id','user');
CREATE FUNCTION reserve_ordered_listing() RETURNS trigger LANGUAGE plpgsql AS $$ DECLARE l listings; BEGIN
  SELECT x.* INTO l FROM listings x WHERE x.id = NEW.listing_id FOR UPDATE;
  IF l.id IS NULL OR NOT EXISTS (SELECT 1 FROM visible_listings WHERE id = l.id) THEN
    RAISE EXCEPTION 'Listing % is no longer available', NEW.listing_id USING ERRCODE = 'check_violation'; END IF;
  IF l.seller_id <> (SELECT seller_id FROM orders WHERE id = NEW.order_id) THEN
    RAISE EXCEPTION 'Listing % belongs to another seller', NEW.listing_id USING ERRCODE = 'check_violation'; END IF;
  NEW.title := l.title; NEW.condition := l.condition; NEW.price_npr := l.price_npr; NEW.size_label := l.size;
  UPDATE listings SET status = 'unavailable' WHERE id = l.id; RETURN NEW; END $$;
CREATE TRIGGER order_items_reserve BEFORE INSERT ON order_items FOR EACH ROW EXECUTE FUNCTION reserve_ordered_listing();
CREATE FUNCTION follow_order_status() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  IF OLD.status <> 'placed' THEN RAISE EXCEPTION 'Order % is already %', OLD.id, OLD.status USING ERRCODE = 'check_violation'; END IF;
  IF NEW.status = 'completed' THEN
    UPDATE listings SET status = 'sold', sold_at = now() WHERE id IN (SELECT listing_id FROM order_items WHERE order_id = NEW.id);
  ELSE
    UPDATE listings SET status = 'available' WHERE status = 'unavailable' AND id IN (SELECT listing_id FROM order_items WHERE order_id = NEW.id);
  END IF; RETURN NULL; END $$;
CREATE TRIGGER orders_follow_status AFTER UPDATE OF status ON orders FOR EACH ROW WHEN (OLD.status IS DISTINCT FROM NEW.status) EXECUTE FUNCTION follow_order_status();
CREATE FUNCTION protect_ordered_listing() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN
  IF EXISTS (SELECT 1 FROM order_items i JOIN orders o ON o.id = i.order_id WHERE i.listing_id = NEW.id AND o.status = 'placed') THEN
    RAISE EXCEPTION 'Listing % has an open order. Complete or cancel the order first', NEW.id USING ERRCODE = 'check_violation'; END IF;
  RETURN NEW; END $$;
CREATE TRIGGER listings_protect_ordered BEFORE UPDATE OF status, deleted_at ON listings FOR EACH ROW
  WHEN (OLD.status IS DISTINCT FROM NEW.status OR OLD.deleted_at IS DISTINCT FROM NEW.deleted_at) EXECUTE FUNCTION protect_ordered_listing();
CREATE FUNCTION place_orders(p_buyer bigint, p_name text, p_phone text, p_district text, p_area text, p_landmark text DEFAULT NULL) RETURNS SETOF bigint LANGUAGE plpgsql AS $$
DECLARE ref uuid := gen_random_uuid(); s bigint; o bigint; BEGIN
  PERFORM 1 FROM users WHERE id = p_buyer FOR UPDATE;
  IF NOT EXISTS (SELECT 1 FROM cart_items WHERE user_id = p_buyer) THEN RAISE EXCEPTION 'The cart is empty' USING ERRCODE = 'check_violation'; END IF;
  FOR s IN SELECT DISTINCT l.seller_id FROM cart_items c JOIN listings l ON l.id = c.listing_id WHERE c.user_id = p_buyer ORDER BY 1 LOOP
    INSERT INTO orders (checkout_ref, buyer_id, seller_id, buyer_name, buyer_phone, buyer_district, buyer_area, buyer_landmark)
      VALUES (ref, p_buyer, s, p_name, p_phone, p_district, p_area, p_landmark) RETURNING id INTO o;
    INSERT INTO order_items (order_id, listing_id, title, size_label, condition, price_npr)
      SELECT o, l.id, l.title, '', l.condition, l.price_npr FROM cart_items c JOIN listings l ON l.id = c.listing_id WHERE c.user_id = p_buyer AND l.seller_id = s ORDER BY l.id;
    RETURN NEXT o;
  END LOOP;
  DELETE FROM cart_items WHERE user_id = p_buyer; END $$;
CREATE VIEW order_totals AS SELECT order_id, count(*) AS items, sum(price_npr) AS total_npr FROM order_items GROUP BY order_id;
CREATE OR REPLACE FUNCTION close_account(p_user bigint) RETURNS void LANGUAGE plpgsql AS $$ BEGIN
  IF EXISTS (SELECT 1 FROM orders WHERE status = 'placed' AND p_user IN (buyer_id, seller_id)) THEN
    RAISE EXCEPTION 'Complete or cancel the open orders first' USING ERRCODE = 'check_violation'; END IF;
  UPDATE listings SET deleted_at = now() WHERE seller_id = p_user AND deleted_at IS NULL;
  UPDATE search_sessions SET user_id = NULL WHERE user_id = p_user; DELETE FROM user_tokens WHERE user_id = p_user;
  UPDATE orders SET buyer_name = 'Deleted user', buyer_phone = '-', buyer_district = '-', buyer_area = '-', buyer_landmark = NULL WHERE buyer_id = p_user;
  DELETE FROM wishlist_items WHERE user_id = p_user; DELETE FROM cart_items WHERE user_id = p_user;
  UPDATE users SET email = 'deleted-' || p_user || '@deleted.invalid', password_hash = '', status = 'deleted', email_verified_at = NULL, session_version = session_version + 1,
    full_name = 'Deleted user', phone = NULL, area = NULL, photo_path = NULL, store_name = NULL, store_about = NULL, store_area = NULL WHERE id = p_user; END $$;

GRANT SELECT, INSERT, UPDATE, DELETE ON wishlist_items, cart_items, orders, order_items, order_totals TO snapthrift_app;
COMMIT;
