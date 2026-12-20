-- Limpieza completa de cuentas de prueba en PostgreSQL.
--
-- Borra usuarios, dispositivos, sesiones, limites de codigo, derechos,
-- historial de compras, movimientos, eventos, soporte, respaldos y actividad
-- para los correos listados en cleanup_emails.
--
-- Las compras canonicas se borran solo cuando la cuenta comercial completa
-- pertenece a los correos indicados. Si una cuenta comercial esta compartida
-- con otro correo, se conserva la compra canonica y solo se desvincula y limpia
-- la informacion de los correos seleccionados.
--
-- Uso:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/cleanup_test_accounts.sql
--
-- No ejecutar sin respaldo. El bloque es atomico: si falla, se revierte todo.

BEGIN;

SET LOCAL lock_timeout = '10s';

CREATE TEMP TABLE cleanup_emails (
    email text PRIMARY KEY
) ON COMMIT DROP;

INSERT INTO cleanup_emails (email)
VALUES
    ('mmaldonado@mmbsoftwares.com'),
    ('mmaldonado@envioxl.com'),
    ('sandbox@envioxl.com'),
    ('marcelomaldonado@gmail.com'),
    ('contact@envioxl.com'),
    ('manena.s.rey.cl@gmail.com'),
    ('martin.santiago.55555@gmail.com'),
    ('martin.maldonado.sco@gmail.com'),
    ('sandbox@envioxl.con'),
    ('martin.maldonado.s.cl@gmail.com'),
    ('mmaldonado@mmbsoftwaresl.com'),
    ('mmaldonando@mmbsoftwares.com'),
    ('demo@vozgymxl.com'),
    ('contacto@envioxl.com'),
    ('martin.maldonado.77777@gmail.com')
ON CONFLICT (email) DO NOTHING;

CREATE TEMP TABLE cleanup_accounts ON COMMIT DROP AS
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

CREATE TEMP TABLE cleanup_candidate_purchases ON COMMIT DROP AS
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

CREATE TEMP TABLE cleanup_purchases ON COMMIT DROP AS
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

CREATE TEMP TABLE cleanup_account_ids ON COMMIT DROP AS
SELECT id FROM cleanup_accounts
UNION
SELECT p.billing_account_id
FROM app_store_purchases p
WHERE p.id IN (SELECT id FROM cleanup_purchases)
  AND p.billing_account_id IS NOT NULL;

-- Si una cuenta comercial compartida tenia uno de los correos como contacto
-- principal, se reemplaza por otro vinculo activo antes de desvincularlo.
WITH replacement AS (
    SELECT
        u.billing_account_id,
        u.email,
        row_number() OVER (
            PARTITION BY u.billing_account_id
            ORDER BY u.created_at, u.email
        ) AS link_order
    FROM app_billing_account_users u
    WHERE u.billing_account_id IN (SELECT id FROM cleanup_account_ids)
      AND u.revoked_at IS NULL
      AND lower(u.email) NOT IN (SELECT email FROM cleanup_emails)
)
UPDATE app_billing_accounts AS a
SET primary_email = (
        SELECT r.email
        FROM replacement r
        WHERE r.billing_account_id = a.id
          AND r.link_order = 1
    ),
    updated_at = now()
WHERE a.id IN (SELECT id FROM cleanup_account_ids)
  AND lower(COALESCE(a.primary_email, '')) IN (
      SELECT email FROM cleanup_emails
  );

-- Historial y derechos del usuario, mas cualquier registro de compras
-- canonicas que quede completamente dentro de la lista de correos.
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

-- Solo elimina cuentas comerciales que hayan quedado sin usuarios ni compras.
DELETE FROM app_billing_accounts AS a
WHERE a.id IN (SELECT id FROM cleanup_account_ids)
  AND NOT EXISTS (
      SELECT 1
      FROM app_billing_account_users u
      WHERE u.billing_account_id = a.id
  )
  AND NOT EXISTS (
      SELECT 1
      FROM app_store_purchases p
      WHERE p.billing_account_id = a.id
  );

-- Seguridad, dispositivos y sesiones.
DELETE FROM app_refresh_tokens AS rt
WHERE rt.device_id IN (
    SELECT d.id
    FROM app_devices d
    WHERE lower(d.email) IN (SELECT email FROM cleanup_emails)
       OR d.user_id IN (
           SELECT u.id
           FROM app_users u
           WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
       )
);

DELETE FROM app_devices AS d
WHERE lower(d.email) IN (SELECT email FROM cleanup_emails)
   OR d.user_id IN (
       SELECT u.id
       FROM app_users u
       WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
   );

DELETE FROM app_enrollment_tickets AS t
WHERE lower(t.email) IN (SELECT email FROM cleanup_emails)
   OR t.user_id IN (
       SELECT u.id
       FROM app_users u
       WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
   );

DELETE FROM app_training_backups AS b
WHERE b.user_id IN (
    SELECT u.id
    FROM app_users u
    WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
);

DELETE FROM verification_codes AS c
WHERE c.user_id IN (
    SELECT u.id
    FROM app_users u
    WHERE lower(u.email) IN (SELECT email FROM cleanup_emails)
);

DELETE FROM app_users
WHERE lower(email) IN (SELECT email FROM cleanup_emails);

-- Verificacion: todas las filas deben quedar en cero.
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

COMMIT;
