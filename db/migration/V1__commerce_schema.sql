-- The commerce schema: what the 2023 storefront sells and the orders it takes.
-- Owned by this repository. Services read and write it; only Flyway changes it.

CREATE SCHEMA IF NOT EXISTS commerce;

CREATE TABLE commerce.products (
    sku          varchar(32)  PRIMARY KEY,
    name         varchar(200) NOT NULL,
    category     varchar(64)  NOT NULL,
    price_cents  integer      NOT NULL CHECK (price_cents >= 0),
    active       boolean      NOT NULL DEFAULT true,
    updated_at   timestamptz  NOT NULL DEFAULT now()
);

CREATE INDEX ix_products_category ON commerce.products (category) WHERE active;

-- One row per SKU per warehouse. "reserved" is held for orders not yet picked.
CREATE TABLE commerce.stock_levels (
    sku             varchar(32) NOT NULL REFERENCES commerce.products (sku),
    warehouse_code  varchar(8)  NOT NULL,
    on_hand         integer     NOT NULL DEFAULT 0 CHECK (on_hand >= 0),
    reserved        integer     NOT NULL DEFAULT 0 CHECK (reserved >= 0),
    PRIMARY KEY (sku, warehouse_code),
    CONSTRAINT ck_stock_reserved_within_on_hand CHECK (reserved <= on_hand)
);

CREATE TABLE commerce.orders (
    id            bigint       GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_number  varchar(20)  NOT NULL UNIQUE,
    -- The ERP's customer number (erp.Customer.CustomerNo). The ERP still owns
    -- customers; there is deliberately no foreign key across the two databases.
    customer_ref  varchar(20)  NOT NULL,
    channel       varchar(16)  NOT NULL
                  CHECK (channel IN ('web', 'partner', 'store', 'legacy')),
    status        varchar(16)  NOT NULL DEFAULT 'PLACED'
                  CHECK (status IN ('PLACED', 'PAID', 'SHIPPED', 'CANCELLED')),
    total_cents   integer      NOT NULL CHECK (total_cents >= 0),
    currency      char(3)      NOT NULL DEFAULT 'USD',
    placed_at     timestamptz  NOT NULL DEFAULT now(),
    updated_at    timestamptz  NOT NULL DEFAULT now()
);

CREATE INDEX ix_orders_customer_ref ON commerce.orders (customer_ref);
CREATE INDEX ix_orders_open ON commerce.orders (status) WHERE status IN ('PLACED', 'PAID');

CREATE TABLE commerce.order_lines (
    order_id          bigint      NOT NULL REFERENCES commerce.orders (id) ON DELETE CASCADE,
    line_no           smallint    NOT NULL,
    sku               varchar(32) NOT NULL REFERENCES commerce.products (sku),
    quantity          integer     NOT NULL CHECK (quantity > 0),
    unit_price_cents  integer     NOT NULL CHECK (unit_price_cents >= 0),
    PRIMARY KEY (order_id, line_no)
);

CREATE INDEX ix_order_lines_sku ON commerce.order_lines (sku);
