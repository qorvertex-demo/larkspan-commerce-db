-- place_order: prices come from the catalogue, lines keep their order, and bad
-- input is refused without writing anything.

DO $$
DECLARE
    v_id     bigint;
    v_number varchar;
    v_total  integer;
    v_lines  integer;
BEGIN
    CALL commerce.place_order('C-100245', 'web',
         '[{"sku": "TNT-2P-ULTRA", "quantity": 1}, {"sku": "STV-CAN-MINI", "quantity": 2}]'::jsonb,
         v_id, v_number);

    ASSERT v_id IS NOT NULL, 'returns the new order id';
    ASSERT v_number ~ '^LK-[0-9]{8}$', format('order number has the LK- shape, got %s', v_number);

    SELECT total_cents INTO v_total FROM commerce.orders WHERE id = v_id;
    ASSERT v_total = 38900 + 2 * 5495, format('total is priced from products, got %s', v_total);

    SELECT count(*) INTO v_lines FROM commerce.order_lines WHERE order_id = v_id;
    ASSERT v_lines = 2, 'one row per line';

    ASSERT (SELECT sku FROM commerce.order_lines WHERE order_id = v_id AND line_no = 2) = 'STV-CAN-MINI',
           'line numbers follow the order the caller sent';
    ASSERT (SELECT status FROM commerce.orders WHERE id = v_id) = 'PLACED', 'a new order is PLACED';
    RAISE NOTICE 'ok: place_order prices and numbers an order';
END;
$$;

DO $$
DECLARE
    v_id     bigint;
    v_number varchar;
    v_before bigint := (SELECT count(*) FROM commerce.orders);
BEGIN
    BEGIN
        CALL commerce.place_order('C-100245', 'web',
             '[{"sku": "JKT-RAIN-2L", "quantity": 1}]'::jsonb, v_id, v_number);
        RAISE EXCEPTION 'an inactive SKU was accepted';
    EXCEPTION WHEN invalid_parameter_value THEN
        NULL;
    END;

    BEGIN
        CALL commerce.place_order('C-100245', 'web',
             '[{"sku": "PAD-R4-INSUL", "quantity": 0}]'::jsonb, v_id, v_number);
        RAISE EXCEPTION 'a zero quantity was accepted';
    EXCEPTION WHEN invalid_parameter_value THEN
        NULL;
    END;

    BEGIN
        CALL commerce.place_order('C-100245', 'web', '[]'::jsonb, v_id, v_number);
        RAISE EXCEPTION 'an empty order was accepted';
    EXCEPTION WHEN invalid_parameter_value THEN
        NULL;
    END;

    ASSERT (SELECT count(*) FROM commerce.orders) = v_before, 'refused orders write nothing';
    RAISE NOTICE 'ok: place_order refuses bad lines';
END;
$$;
