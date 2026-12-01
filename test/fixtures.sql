-- Reference data the tests run against. Not a migration: production products
-- arrive from the catalogue team's feed, not from this repository.

INSERT INTO commerce.products (sku, name, category, price_cents, active) VALUES
    ('TNT-2P-ULTRA',  'Ridgeback 2P Ultralight Tent',   'shelter',   38900, true),
    ('BAG-20F-DOWN',  'Larkspan 20°F Down Sleeping Bag', 'sleep',     27450, true),
    ('PAD-R4-INSUL',  'Insulated Air Pad R4.2',          'sleep',     15900, true),
    ('STV-CAN-MINI',  'Canister Mini Stove',             'cook',       5495, true),
    ('PCK-55L-TREK',  'Trek 55L Pack',                   'packs',     24900, true),
    ('JKT-RAIN-2L',   'Two-Layer Rain Shell (retired)',  'apparel',   12900, false);

INSERT INTO commerce.stock_levels (sku, warehouse_code, on_hand, reserved) VALUES
    ('TNT-2P-ULTRA', 'RNO1', 12, 0),
    ('BAG-20F-DOWN', 'RNO1',  4, 0),
    ('PAD-R4-INSUL', 'RNO1', 30, 0),
    ('STV-CAN-MINI', 'RNO1',  1, 0),
    ('PCK-55L-TREK', 'RNO1',  8, 0),
    ('TNT-2P-ULTRA', 'ATL2',  3, 0);
