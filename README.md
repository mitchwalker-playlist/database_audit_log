# PostgreSQL Audit Log Prototype

A small prototype to demonstrate trigger based audit logging that captures all INSERT, UPDATE, and DELETE operations on tracked tables. Each audit entry records the full old/new row values as JSONB.

Includes a simple sample database to demonstrate the tracking.

## Schema

- **customers** — email, name
- **subscriptions** — plan, status, linked to customer
- **payments** — amount, currency, status, linked to subscription
- **audit_log** — the audit trail

### audit_log columns

| Column | Description |
|--------|-------------|
| table_name | Source table |
| record_id | Primary key of the affected row |
| operation | INSERT, UPDATE, or DELETE |
| old_values | Full row before change (JSONB, null on INSERT) |
| new_values | Full row after change (JSONB, null on DELETE) |
| changed_by | PostgreSQL role that made the change |
| changed_at | Timestamp of the change |

## Quick Start

```bash
docker compose up -d
```

Postgres will auto-run the SQL files in `sql/` on first boot (alphabetical order), creating the schema, audit infrastructure, triggers, and demo data.

## Connect

```bash
psql postgresql://app_user:changeme@localhost:5432/sample_db
```

## View Audit Log

```sql
SELECT * FROM audit_log ORDER BY changed_at, id;
```

## Reset

```bash
docker compose down -v
docker compose up -d
```

The `-v` flag removes the data volume so init scripts re-run on next start.

## Adding Audit to New Tables

```sql
CREATE TRIGGER audit_your_table
    AFTER INSERT OR UPDATE OR DELETE ON your_table
    FOR EACH ROW EXECUTE FUNCTION audit_trigger_func();
```

The only requirement is that the table has an `id` column.

## Example
```
 id |  table_name   | record_id | operation |                                                                                old_values                                                                                 |                                                                                new_values                                                                                 | changed_by |  client_ip   |          changed_at           
----+---------------+-----------+-----------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------+---------------------------------------------------------------------------------------------------------------------------------------------------------------------------+------------+--------------+-------------------------------
  1 | customers     | 1         | INSERT    |                                                                                                                                                                           | {"id": 1, "name": "Alice Johnson", "email": "alice@example.com", "created_at": "2026-06-17T15:27:49.287154+00:00"}                                                        | app_user   |              | 2026-06-17 15:27:49.287154+00
  2 | customers     | 2         | INSERT    |                                                                                                                                                                           | {"id": 2, "name": "Bob Smith", "email": "bob@example.com", "created_at": "2026-06-17T15:27:49.287154+00:00"}                                                              | app_user   |              | 2026-06-17 15:27:49.287154+00
  3 | subscriptions | 1         | INSERT    |                                                                                                                                                                           | {"id": 1, "plan": "pro", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 1, "cancelled_at": null}                                    | app_user   |              | 2026-06-17 15:27:49.288179+00
  4 | subscriptions | 2         | INSERT    |                                                                                                                                                                           | {"id": 2, "plan": "basic", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 2, "cancelled_at": null}                                  | app_user   |              | 2026-06-17 15:27:49.288179+00
  5 | payments      | 1         | INSERT    |                                                                                                                                                                           | {"id": 1, "status": "completed", "paid_at": "2026-06-17T15:27:49.288672+00:00", "currency": "USD", "amount_cents": 2999, "subscription_id": 1}                            | app_user   |              | 2026-06-17 15:27:49.288672+00
  6 | payments      | 2         | INSERT    |                                                                                                                                                                           | {"id": 2, "status": "completed", "paid_at": "2026-06-17T15:27:49.288672+00:00", "currency": "USD", "amount_cents": 999, "subscription_id": 2}                             | app_user   |              | 2026-06-17 15:27:49.288672+00
  7 | subscriptions | 1         | UPDATE    | {"id": 1, "plan": "pro", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 1, "cancelled_at": null}                                    | {"id": 1, "plan": "enterprise", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 1, "cancelled_at": null}                             | app_user   |              | 2026-06-17 15:27:49.289007+00
  8 | subscriptions | 2         | UPDATE    | {"id": 2, "plan": "basic", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 2, "cancelled_at": null}                                  | {"id": 2, "plan": "basic", "status": "cancelled", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 2, "cancelled_at": "2026-06-17T15:27:49.289238+00:00"} | app_user   |              | 2026-06-17 15:27:49.289238+00
  9 | customers     | 1         | UPDATE    | {"id": 1, "name": "Alice Johnson", "email": "alice@example.com", "created_at": "2026-06-17T15:27:49.287154+00:00"}                                                        | {"id": 1, "name": "Alice Johnson", "email": "alice@newdomain.com", "created_at": "2026-06-17T15:27:49.287154+00:00"}                                                      | app_user   |              | 2026-06-17 15:27:49.289415+00
 10 | payments      | 2         | DELETE    | {"id": 2, "status": "completed", "paid_at": "2026-06-17T15:27:49.288672+00:00", "currency": "USD", "amount_cents": 999, "subscription_id": 2}                             |                                                                                                                                                                           | app_user   |              | 2026-06-17 15:27:49.289625+00
 11 | subscriptions | 3         | INSERT    |                                                                                                                                                                           | {"id": 3, "plan": "pro", "status": "active", "started_at": "2026-06-17T15:37:12.003909+00:00", "customer_id": 1, "cancelled_at": null}                                    | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.003909+00
 12 | subscriptions | 4         | INSERT    |                                                                                                                                                                           | {"id": 4, "plan": "basic", "status": "active", "started_at": "2026-06-17T15:37:12.003909+00:00", "customer_id": 2, "cancelled_at": null}                                  | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.003909+00
 13 | payments      | 3         | INSERT    |                                                                                                                                                                           | {"id": 3, "status": "completed", "paid_at": "2026-06-17T15:37:12.009641+00:00", "currency": "USD", "amount_cents": 2999, "subscription_id": 1}                            | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.009641+00
 14 | payments      | 4         | INSERT    |                                                                                                                                                                           | {"id": 4, "status": "completed", "paid_at": "2026-06-17T15:37:12.009641+00:00", "currency": "USD", "amount_cents": 999, "subscription_id": 2}                             | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.009641+00
 15 | subscriptions | 1         | UPDATE    | {"id": 1, "plan": "enterprise", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 1, "cancelled_at": null}                             | {"id": 1, "plan": "enterprise", "status": "active", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 1, "cancelled_at": null}                             | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.011022+00
 16 | subscriptions | 3         | UPDATE    | {"id": 3, "plan": "pro", "status": "active", "started_at": "2026-06-17T15:37:12.003909+00:00", "customer_id": 1, "cancelled_at": null}                                    | {"id": 3, "plan": "enterprise", "status": "active", "started_at": "2026-06-17T15:37:12.003909+00:00", "customer_id": 1, "cancelled_at": null}                             | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.011022+00
 17 | subscriptions | 2         | UPDATE    | {"id": 2, "plan": "basic", "status": "cancelled", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 2, "cancelled_at": "2026-06-17T15:27:49.289238+00:00"} | {"id": 2, "plan": "basic", "status": "cancelled", "started_at": "2026-06-17T15:27:49.288179+00:00", "customer_id": 2, "cancelled_at": "2026-06-17T15:37:12.011877+00:00"} | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.011877+00
 18 | subscriptions | 4         | UPDATE    | {"id": 4, "plan": "basic", "status": "active", "started_at": "2026-06-17T15:37:12.003909+00:00", "customer_id": 2, "cancelled_at": null}                                  | {"id": 4, "plan": "basic", "status": "cancelled", "started_at": "2026-06-17T15:37:12.003909+00:00", "customer_id": 2, "cancelled_at": "2026-06-17T15:37:12.011877+00:00"} | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.011877+00
 19 | customers     | 1         | UPDATE    | {"id": 1, "name": "Alice Johnson", "email": "alice@newdomain.com", "created_at": "2026-06-17T15:27:49.287154+00:00"}                                                      | {"id": 1, "name": "Alice Johnson", "email": "alice@newdomain.com", "created_at": "2026-06-17T15:27:49.287154+00:00"}                                                      | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.012567+00
 20 | payments      | 4         | DELETE    | {"id": 4, "status": "completed", "paid_at": "2026-06-17T15:37:12.009641+00:00", "currency": "USD", "amount_cents": 999, "subscription_id": 2}                             |                                                                                                                                                                           | app_user   | 192.168.65.1 | 2026-06-17 15:37:12.01334+00
(20 rows)
```
