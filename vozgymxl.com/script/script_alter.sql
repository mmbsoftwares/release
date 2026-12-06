-- Alteraciones para separar las cuentas de app_users por tienda.
--
-- Ejecutar despues de los scripts de creacion:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_alter.sql
--
-- Es idempotente. No modifica datos comerciales ni otras tablas.

BEGIN;

-- provider_id no tiene DEFAULT. Los registros historicos se completan desde
-- device_os: android corresponde a Google Play e ios a App Store.
ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS provider_id text;

UPDATE app_users
   SET provider_id = CASE lower(btrim(device_os))
                         WHEN 'android' THEN 'google_play'
                         WHEN 'ios' THEN 'app_store'
                         ELSE NULL
                     END
 WHERE provider_id IS NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM pg_constraint
         WHERE conrelid = 'app_users'::regclass
           AND conname = 'app_users_provider_id_valid'
    ) THEN
        ALTER TABLE app_users
            ADD CONSTRAINT app_users_provider_id_valid CHECK (
                provider_id IS NULL
                OR provider_id IN ('google_play', 'app_store')
            );
    END IF;
END;
$$;

-- La clave anterior solo permitia un correo por aplicacion. La nueva clave
-- permite una cuenta por correo y tienda. COALESCE tambien evita duplicar dos
-- filas activas cuyo provider_id sea NULL.
DROP INDEX IF EXISTS app_users_app_email_active_key;
CREATE UNIQUE INDEX IF NOT EXISTS app_users_app_email_provider_active_key
    ON app_users (appid, email, COALESCE(provider_id, ''))
    WHERE deleted_at IS NULL;

-- purchase_account_id sigue siendo unico globalmente e id sigue siendo la PK.
CREATE UNIQUE INDEX IF NOT EXISTS app_users_purchase_account_id_key
    ON app_users (purchase_account_id)
    WHERE purchase_account_id IS NOT NULL;

COMMIT;
