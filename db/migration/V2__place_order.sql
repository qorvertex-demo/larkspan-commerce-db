-- place_order: the one way an order enters the commerce schema.
--
-- Callers pass SKUs and quantities only. Prices are read from commerce.products
-- here, so no client can set its own price. Called from order-service as
--   CALL commerce.place_order(?, ?, ?::jsonb, NULL, NULL)

CREATE SEQUENCE commerce.order_number_seq START WITH 100001;

CREATE OR REPLACE PROCEDURE commerce.place_order(
    p_customer_ref        varchar,
    p_channel             varchar,
    p_lines               jsonb,          -- [{"sku": "TNT-2P-ULTRA", "quantity": 1}, ...]
    INOUT p_order_id      bigint  DEFAULT NULL,
    INOUT p_order_number  varchar DEFAULT NULL)
LANGUAGE plpgsql
AS $$
DECLARE
    v_total integer;
BEGIN
    IF p_lines IS NULL OR jsonb_typeof(p_lines) <> 'array' OR jsonb_array_length(p_lines) = 0 THEN
        RAISE EXCEPTION 'an order needs at least one line' USING ERRCODE = '22023';
    END IF;

    IF EXISTS (
        SELECT 1
          FROM jsonb_array_elements(p_lines) AS e(line)
          LEFT JOIN commerce.products p
                 ON p.sku = e.line ->> 'sku' AND p.active
         WHERE p.sku IS NULL
            OR coalesce((e.line ->> 'quantity')::integer, 0) <= 0
    ) THEN
        RAISE EXCEPTION 'unknown or inactive SKU, or a line without a positive quantity'
              USING ERRCODE = '22023';
    END IF;

    SELECT sum(p.price_cents * (e.line ->> 'quantity')::integer)
      INTO v_total
      FROM jsonb_array_elements(p_lines) AS e(line)
      JOIN commerce.products p ON p.sku = e.line ->> 'sku';

    p_order_number := 'LK-' || lpad(nextval('commerce.order_number_seq')::text, 8, '0');

    INSERT INTO commerce.orders (order_number, customer_ref, channel, status, total_cents)
    VALUES (p_order_number, p_customer_ref, p_channel, 'PLACED', v_total)
    RETURNING id INTO p_order_id;

    INSERT INTO commerce.order_lines (order_id, line_no, sku, quantity, unit_price_cents)
    SELECT p_order_id, e.ord, p.sku, (e.line ->> 'quantity')::integer, p.price_cents
      FROM jsonb_array_elements(p_lines) WITH ORDINALITY AS e(line, ord)
      JOIN commerce.products p ON p.sku = e.line ->> 'sku';
END;
$$;
