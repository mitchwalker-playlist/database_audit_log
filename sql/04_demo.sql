/*
    This script generates changes to the sample tables, which will
    invoke the audit trigger and log the changes
*/


-- Insert some customers
INSERT INTO customers (email, name) VALUES
    ('alice@example.com', 'Alice Johnson'),
    ('bob@example.com', 'Bob Smith');

-- Create subscriptions
INSERT INTO subscriptions (customer_id, plan, status) VALUES
    (1, 'pro', 'active'),
    (2, 'basic', 'active');

-- Record payments
INSERT INTO payments (subscription_id, amount_cents, currency, status, paid_at) VALUES
    (1, 2999, 'USD', 'completed', now()),
    (2, 999, 'USD', 'completed', now());

-- Update: Alice upgrades, Bob cancels
UPDATE subscriptions SET plan = 'enterprise' WHERE customer_id = 1;
UPDATE subscriptions SET status = 'cancelled', cancelled_at = now() WHERE customer_id = 2;

-- Update: fix Alice's email
UPDATE customers SET email = 'alice@newdomain.com' WHERE id = 1;

-- Delete: remove Bob's payment
DELETE FROM payments WHERE subscription_id = 2;

-- Show the audit log
SELECT
    id,
    table_name,
    record_id,
    operation,
    old_values,
    new_values,
    changed_by,
    changed_at
FROM audit_log
ORDER BY changed_at, id;
