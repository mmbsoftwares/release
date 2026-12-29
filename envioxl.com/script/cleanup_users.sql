-- Limpieza simple de cuentas de prueba compatible con SQLite y PostgreSQL.
--
-- Solo procesa estos correos:
--   mmaldonado@mmbsoftwares.com
--   mmaldonado@envioxl.com
--
-- El archivo contiene un DELETE directo por tabla, sin CTE, tablas temporales,
-- UPDATE ni cambios de esquema.
--
-- Uso:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -1 -f db/cleanup_users.sql
--   sqlite3 db/envioxl-apps.db < db/cleanup_users.sql
--
-- No ejecutar sin respaldo.

DELETE FROM app_store_purchase_identifiers
WHERE store_purchase_id IN (
    SELECT id
    FROM app_store_purchases
    WHERE billing_account_id IN (
        SELECT id
        FROM app_billing_accounts
        WHERE lower(COALESCE(primary_email, '')) IN (
            'mmaldonado@mmbsoftwares.com',
            'mmaldonado@envioxl.com'
        )
    )
);

DELETE FROM app_store_purchases
WHERE billing_account_id IN (
    SELECT id
    FROM app_billing_accounts
    WHERE lower(COALESCE(primary_email, '')) IN (
        'mmaldonado@mmbsoftwares.com',
        'mmaldonado@envioxl.com'
    )
);

DELETE FROM app_billing_movements
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_payment_events
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_entitlements
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_unclaimed_store_events
WHERE lower(COALESCE(claimed_email, '')) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_support_tickets
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_workout_events
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_code_request_limits
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_billing_account_users
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);

DELETE FROM app_billing_accounts
WHERE lower(COALESCE(primary_email, '')) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
)
AND NOT EXISTS (
    SELECT 1
    FROM app_billing_account_users
    WHERE billing_account_id = app_billing_accounts.id
)
AND NOT EXISTS (
    SELECT 1
    FROM app_store_purchases
    WHERE billing_account_id = app_billing_accounts.id
);

DELETE FROM app_refresh_tokens
WHERE device_id IN (
    SELECT id
    FROM app_devices
    WHERE lower(email) IN (
        'mmaldonado@mmbsoftwares.com',
        'mmaldonado@envioxl.com'
    )
    OR user_id IN (
        SELECT id
        FROM app_users
        WHERE lower(email) IN (
            'mmaldonado@mmbsoftwares.com',
            'mmaldonado@envioxl.com'
        )
    )
);

DELETE FROM app_devices
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
)
OR user_id IN (
    SELECT id
    FROM app_users
    WHERE lower(email) IN (
        'mmaldonado@mmbsoftwares.com',
        'mmaldonado@envioxl.com'
    )
);

DELETE FROM app_enrollment_tickets
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
)
OR user_id IN (
    SELECT id
    FROM app_users
    WHERE lower(email) IN (
        'mmaldonado@mmbsoftwares.com',
        'mmaldonado@envioxl.com'
    )
);

DELETE FROM app_training_backups
WHERE user_id IN (
    SELECT id
    FROM app_users
    WHERE lower(email) IN (
        'mmaldonado@mmbsoftwares.com',
        'mmaldonado@envioxl.com'
    )
);

DELETE FROM verification_codes
WHERE user_id IN (
    SELECT id
    FROM app_users
    WHERE lower(email) IN (
        'mmaldonado@mmbsoftwares.com',
        'mmaldonado@envioxl.com'
    )
);

DELETE FROM app_users
WHERE lower(email) IN (
    'mmaldonado@mmbsoftwares.com',
    'mmaldonado@envioxl.com'
);
