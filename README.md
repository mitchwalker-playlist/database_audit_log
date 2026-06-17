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
