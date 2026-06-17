/*
    The audit logging table, index, and trigger function
*/


CREATE TABLE audit_log (
    id BIGSERIAL PRIMARY KEY,
    table_name TEXT NOT NULL,
    record_id TEXT NOT NULL,
    operation VARCHAR(10) NOT NULL,
    old_values JSONB,
    new_values JSONB,
    changed_by TEXT NOT NULL DEFAULT current_user,
    client_ip INET DEFAULT inet_client_addr(),
    changed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_audit_log_table_record ON audit_log (table_name, record_id);
CREATE INDEX idx_audit_log_changed_at ON audit_log (changed_at);

CREATE OR REPLACE FUNCTION audit_trigger_func()
RETURNS TRIGGER AS $$
DECLARE
    record_id TEXT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        record_id := OLD.id::TEXT;
        INSERT INTO audit_log (table_name, record_id, operation, old_values, client_ip)
        VALUES (TG_TABLE_NAME, record_id, 'DELETE', to_jsonb(OLD), inet_client_addr());
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        record_id := NEW.id::TEXT;
        INSERT INTO audit_log (table_name, record_id, operation, old_values, new_values, client_ip)
        VALUES (TG_TABLE_NAME, record_id, 'UPDATE', to_jsonb(OLD), to_jsonb(NEW), inet_client_addr());
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        record_id := NEW.id::TEXT;
        INSERT INTO audit_log (table_name, record_id, operation, new_values, client_ip)
        VALUES (TG_TABLE_NAME, record_id, 'INSERT', to_jsonb(NEW), inet_client_addr());
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;
