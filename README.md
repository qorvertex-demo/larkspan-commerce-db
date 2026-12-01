> **Part of the [QorVertex live demo](https://qorvertex.com).** A small sample application that shows one part of Larkspan Outfitters, a fictional retailer whose repositories span two generations of technology, coupled through shared databases, message queues and API contracts. It is intentionally minimal and not production code.

# commerce-db

> **Larkspan Outfitters is a fictional company.** This repository is sample code
> written for the QorVertex demo; the business, its people and its data are invented.

The `commerce` schema on PostgreSQL: products, stock, and the orders the 2023
storefront takes. **This repository owns the schema.** Services read and write
it, and only the Flyway migrations here change its shape.

| object | kind | written by | read by |
|---|---|---|---|
| `commerce.products` | table | catalog team feed | catalog-service, partner-portal, reporting |
| `commerce.stock_levels` | table | `reserve_stock` | inventory-service |
| `commerce.stock_reservations` | table | `reserve_stock` | inventory-service |
| `commerce.orders` | table | `place_order` | order-service, store-admin, partner-portal, reporting |
| `commerce.order_lines` | table | `place_order` | order-service, partner-portal, reporting |
| `commerce.place_order` | procedure | — | order-service |
| `commerce.reserve_stock` | procedure | — | inventory-service |

`orders.customer_ref` is the ERP's customer number. Customers still live in the
legacy ERP database (`erp-db`), so there is no foreign key across the two.

## Migrations

```
db/migration/V1__commerce_schema.sql   tables and indexes
db/migration/V2__place_order.sql       the order entry procedure
db/migration/V3__reserve_stock.sql     stock reservation (idempotent)
```

Apply with Flyway, taking the connection from the environment
(`FLYWAY_URL`, `FLYWAY_USER`, `FLYWAY_PASSWORD`):

```bash
flyway -configFiles=flyway.conf migrate
```

## Tests

```bash
./test/run.sh
```

Starts a throwaway `postgres:16-alpine` container, applies every migration,
loads `test/fixtures.sql` and runs each `test/*.test.sql`. Needs only Docker.

## License

MIT
