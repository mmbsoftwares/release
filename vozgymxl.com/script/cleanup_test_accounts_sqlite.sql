-- Limpieza completa de cuentas de prueba en SQLite local.
--
-- No ejecutar sobre una base real sin respaldo. El bloque es atomico.
--
-- Uso:
--   sqlite3 db/vozgymxl.db < db/cleanup_test_accounts_sqlite.sql

PRAGMA foreign_keys = ON;

BEGIN IMMEDIATE;

CREATE TEMP TABLE cleanup_emails (
    email TEXT PRIMARY KEY
);

INSERT OR IGNORE INTO cleanup_emails (email)
VALUES
    ('mmaldonado@mmbsoftwares.com'),
    ('mmaldonado@envioxl.com'),
    ('sandbox@envioxl.com'),
    ('marcelomaldonado@gmail.com'),
    ('contact@envioxl.com'),
    ('manena.s.rey.cl@gmail.com'),
    ('martin.santiago.55555@gmail.com'),
    ('martin.maldonado.sco@gmail.com'),
    ('martin.maldonado.77777@gmail.com'),
    ('sandbox@envioxl.con'),
    ('martin.maldonado.s.cl@gmail.com'),
    ('mmaldonado@mmbsoftwaresl.com'),
    ('mmaldonando@mmbsoftwares.com'),
    ('demo@vozgymxl.com'),
    ('contacto@envioxl.com');

CREATE TEMP TABLE cleanup_accounts AS
SELECT DISTINCT a.id
FROM app_billing_accounts a
WHERE lower(COALESCE(a.primary_email, '')) IN (
    SELECT email FROM cleanup_emails
)
UNION
SELECT DISTINCT u.billing_account_id
FROM app_billing_account_users u
WHERE lower(u.email) IN (
    SELECT email FROM cleanup_emails
);

CREATE TEMP TABLE cleanup_candidate_purchases AS
SELECT DISTINCT p.id
FROM app_store_purchases p
WHERE p.billing_account_id IN (SELECT id FROM cleanup_accounts)
UNION
SELECT DISTINCT e.store_purchase_id
FROM app_payment_events e
WHERE lower(e.email) IN (SELECT email FROM cleanup_emails)
  AND e.store_purchase_id IS NOT NULL
UNION
SELECT DISTINCT m.store_purchase_id
FROM app_billing_movements m
WHERE lower(m.email) IN (SELECT email FROM cleanup_emails)
  AND m.store_purchase_id IS NOT NULL
UNION
SELECT DISTINCT x.store_purchase_id
FROM app_entitlements x
WHERE lower(x.email) IN (SELECT email FROM cleanup_emails)
  AND x.store_purchase_id IS NOT NULL;

CREATE TEMP TABLE cleanup_purchases AS
SELECT p.id
FROM app_store_purchases p
WHERE p.id IN (SELECT id FROM cleanup_candidate_purchases)
  AND NOT EXISTS (
      SELECT 1
      FROM app_billing_account_users u
      WHERE u.billing_account_id = p.billing_account_id
        AND lower(u.email) NOT IN (SELECT email FROM cleanup_emails)
  )
  AND NOT EXISTS (
      SELECT 1
      FROM app_payment_events e
      WHERE e.store_purchase_id = p.id
        AND lower(e.email) NOT IN (SELECT email FROM cleanup_emails)
  )
  AND NOT EXISTS (
      SELECT 1
      FROM app_billing_movements m
      WHERE m.store_purchase_id = p.id
        AND lower(m.email) NOT IN (SELECT email FROM cleanup_emails)
  )
  AND NOT EXISTS (
      SELECT 1
      FROM app_entitlements x
      WHERE x.store_purchase_id = p.id
        AND lower(x.email) NOT IN (SELECT email FROM cleanup_emails)
  );

CREATE TEMP TABLE cleanup_account_ids AS
SELECT id FROM cleanup_accounts
UNION
SELECT p.billing_account_id
FROM app_store_purchases p
WHERE p.id IN (SELECT id FROM cleanup_purchases)
  AND p.billing_account_id IS NOT NULL;

UPDATE app_billing_accounts
SET primary_email = (
        SELECT u.email
        FROM app_billing_account_users u
        WHERE u.billing_account_id = app_billing_accounts.id
          AND u.revoked_at IS NULL
          AND lower(u.email) NOT IN (SELECT email FROM cleanup_emails)
        ORDER BY u.created_at, u.email
        LIMIT 1
    ),
    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now')
WHERE id IN (SELECT id FROM cleanup_account_ids)
  AND lower(COALESCE(primary_email, '')) IN (
      SELECT email FROM cleanup_emails
  );

DELETE FROM app_billing_movements
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
   OR store_purchase_id IN (SELECT id FROM cleanup_purchases);

DELETE FROM app_payment_events
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
   OR store_purchase_id IN (SELECT id FROM cleanup_purchases);

DELETE FROM app_entitlements
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
   OR store_purchase_id IN (SELECT id FROM cleanup_purchases);

DELETE FROM app_unclaimed_store_events
WHERE lower(COALESCE(claimed_email, '')) IN (
    SELECT email FROM cleanup_emails
);

DELETE FROM app_support_tickets
WHERE lower(email) IN (SELECT email FROM cleanup_emails);

DELETE FROM app_workout_events
WHERE lower(email) IN (SELECT email FROM cleanup_emails);

DELETE FROM app_code_request_limits
WHERE lower(email) IN (SELECT email FROM cleanup_emails);

DELETE FROM app_store_purchase_identifiers
WHERE store_purchase_id IN (SELECT id FROM cleanup_purchases);

DELETE FROM app_store_purchases
WHERE id IN (SELECT id FROM cleanup_purchases);

DELETE FROM app_billing_account_users
WHERE lower(email) IN (SELECT email FROM cleanup_emails);

DELETE FROM app_billing_accounts
WHERE id IN (SELECT id FROM cleanup_account_ids)
  AND NOT EXISTS (
      SELECT 1
      FROM app_billing_account_users u
      WHERE u.billing_account_id = app_billing_accounts.id
  )
  AND NOT EXISTS (
      SELECT 1
      FROM app_store_purchases p
      WHERE p.billing_account_id = app_billing_accounts.id
  );

DELETE FROM app_refresh_tokens
WHERE device_id IN (
    SELECT d.id
    FROM app_devices d
    WHERE lower(d.email) IN (SELECT email FROM cleanup_emails)
       OR d.user_id IN (
           SELECT u.id
           FROM app_users u
           WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
       )
);

DELETE FROM app_devices
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
   OR user_id IN (
       SELECT u.id
       FROM app_users u
       WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
   );

DELETE FROM app_enrollment_tickets
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
   OR user_id IN (
       SELECT u.id
       FROM app_users u
       WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
   );

DELETE FROM app_training_backups
WHERE user_id IN (
    SELECT u.id
    FROM app_users u
    WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
);

DELETE FROM verification_codes
WHERE user_id IN (
    SELECT u.id
    FROM app_users u
    WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
);

DELETE FROM app_users
WHERE lower(email) IN (SELECT email FROM cleanup_emails);

SELECT 'app_users' AS tabla, count(*) AS restantes
FROM app_users
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_devices', count(*)
FROM app_devices
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_entitlements', count(*)
FROM app_entitlements
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_payment_events', count(*)
FROM app_payment_events
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_billing_movements', count(*)
FROM app_billing_movements
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_billing_account_users', count(*)
FROM app_billing_account_users
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_support_tickets', count(*)
FROM app_support_tickets
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_workout_events', count(*)
FROM app_workout_events
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_code_request_limits', count(*)
FROM app_code_request_limits
WHERE lower(email) IN (SELECT email FROM cleanup_emails)
UNION ALL
SELECT 'app_unclaimed_store_events', count(*)
FROM app_unclaimed_store_events
WHERE lower(COALESCE(claimed_email, '')) IN (
    SELECT email FROM cleanup_emails
)
UNION ALL
SELECT 'app_billing_accounts', count(*)
FROM app_billing_accounts
WHERE lower(COALESCE(primary_email, '')) IN (
    SELECT email FROM cleanup_emails
);

DROP TABLE cleanup_account_ids;
DROP TABLE cleanup_purchases;
DROP TABLE cleanup_candidate_purchases;
DROP TABLE cleanup_accounts;
DROP TABLE cleanup_emails;

COMMIT;
