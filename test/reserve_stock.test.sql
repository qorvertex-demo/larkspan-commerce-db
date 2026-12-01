-- reserve_stock: all lines or none, idempotent, and never more than on hand.

DO $$
DECLARE
    v_id       bigint;
    v_number   varchar;
    v_ok       boolean;
    v_reserved integer;
BEGIN
    CALL commerce.place_order('C-200310', 'web',
         '[{"sku": "BAG-20F-DOWN", "quantity": 1}, {"sku": "PAD-R4-INSUL", "quantity": 1},
           {"sku": "BAG-20F-DOWN", "quantity": 1}]'::jsonb,
         v_id, v_number);

    CALL commerce.reserve_stock(v_id, 'RNO1', v_ok);
    ASSERT v_ok, 'stock is available, so the order is reserved';

    SELECT reserved INTO v_reserved FROM commerce.stock_levels
     WHERE sku = 'BAG-20F-DOWN' AND warehouse_code = 'RNO1';
    ASSERT v_reserved = 2, format('two lines of one SKU reserve their sum, got %s', v_reserved);

    CALL commerce.reserve_stock(v_id, 'RNO1', v_ok);
    ASSERT v_ok, 'a repeated call reports success';
    ASSERT (SELECT reserved FROM commerce.stock_levels
             WHERE sku = 'BAG-20F-DOWN' AND warehouse_code = 'RNO1') = 2,
           'a repeated call reserves nothing more';
    RAISE NOTICE 'ok: reserve_stock reserves once';
END;
$$;

DO $$
DECLARE
    v_id     bigint;
    v_number varchar;
    v_ok     boolean;
BEGIN
    -- Only one stove is on hand in RNO1; the tent line alone would fit.
    CALL commerce.place_order('C-200311', 'partner',
         '[{"sku": "TNT-2P-ULTRA", "quantity": 1}, {"sku": "STV-CAN-MINI", "quantity": 2}]'::jsonb,
         v_id, v_number);

    CALL commerce.reserve_stock(v_id, 'RNO1', v_ok);
    ASSERT NOT v_ok, 'one short line means no reservation';
    ASSERT (SELECT reserved FROM commerce.stock_levels
             WHERE sku = 'TNT-2P-ULTRA' AND warehouse_code = 'RNO1') = 0,
           'the line that would have fit was not reserved either';
    ASSERT NOT EXISTS (SELECT 1 FROM commerce.stock_reservations WHERE order_id = v_id),
           'no reservation rows are left behind';

    CALL commerce.reserve_stock(v_id, 'ZZZ9', v_ok);
    ASSERT NOT v_ok, 'a warehouse that stocks none of it cannot reserve';
    RAISE NOTICE 'ok: reserve_stock is all or nothing';
END;
$$;
