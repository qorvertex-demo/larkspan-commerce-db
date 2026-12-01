-- reserve_stock: hold stock for every line of an order in one warehouse, or
-- for none of them. Called by inventory-service when it sees order.placed:
--   CALL commerce.reserve_stock(@OrderId, @WarehouseCode, NULL)
--
-- Safe to call twice for the same order (Kafka delivers at least once): the
-- second call finds the reservation and reports success without adding to it.

CREATE TABLE commerce.stock_reservations (
    order_id        bigint      NOT NULL REFERENCES commerce.orders (id) ON DELETE CASCADE,
    sku             varchar(32) NOT NULL,
    warehouse_code  varchar(8)  NOT NULL,
    quantity        integer     NOT NULL CHECK (quantity > 0),
    reserved_at     timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (order_id, sku),
    FOREIGN KEY (sku, warehouse_code) REFERENCES commerce.stock_levels (sku, warehouse_code)
);

CREATE OR REPLACE PROCEDURE commerce.reserve_stock(
    p_order_id        bigint,
    p_warehouse_code  varchar,
    INOUT p_reserved  boolean DEFAULT NULL)
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM commerce.stock_reservations WHERE order_id = p_order_id) THEN
        p_reserved := true;
        RETURN;
    END IF;

    -- Lock this order's stock rows so two orders cannot both take the last unit.
    PERFORM 1
       FROM commerce.stock_levels s
       JOIN commerce.order_lines ol ON ol.sku = s.sku
      WHERE ol.order_id = p_order_id
        AND s.warehouse_code = p_warehouse_code
        FOR UPDATE OF s;

    IF NOT EXISTS (SELECT 1 FROM commerce.order_lines WHERE order_id = p_order_id) THEN
        RAISE EXCEPTION 'order % has no lines', p_order_id USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
        SELECT 1
          FROM (SELECT sku, sum(quantity) AS qty
                  FROM commerce.order_lines
                 WHERE order_id = p_order_id
                 GROUP BY sku) need
          LEFT JOIN commerce.stock_levels s
                 ON s.sku = need.sku AND s.warehouse_code = p_warehouse_code
         WHERE s.sku IS NULL OR s.on_hand - s.reserved < need.qty
    ) THEN
        p_reserved := false;
        RETURN;
    END IF;

    INSERT INTO commerce.stock_reservations (order_id, sku, warehouse_code, quantity)
    SELECT p_order_id, sku, p_warehouse_code, sum(quantity)
      FROM commerce.order_lines
     WHERE order_id = p_order_id
     GROUP BY sku;

    UPDATE commerce.stock_levels s
       SET reserved = s.reserved + r.quantity
      FROM commerce.stock_reservations r
     WHERE r.order_id = p_order_id
       AND s.sku = r.sku
       AND s.warehouse_code = r.warehouse_code;

    p_reserved := true;
END;
$$;
