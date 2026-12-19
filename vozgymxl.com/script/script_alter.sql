-- SCRIPT PARA MODIFICACIONES
--
-- Migracion idempotente de PostgreSQL. Debe aplicarse con respaldo previo en
-- produccion.
--
-- Agrega a app_profiles los identificadores de las tiendas y completa la fila
-- base de VozGymXL sin sobrescribir valores ya configurados.

BEGIN;

ALTER TABLE app_profiles
    ADD COLUMN IF NOT EXISTS app_store_id   text,
    ADD COLUMN IF NOT EXISTS android_app_id text;

ALTER TABLE app_profiles
    DROP CONSTRAINT IF EXISTS app_profiles_app_store_id_valid,
    ADD CONSTRAINT app_profiles_app_store_id_valid CHECK (
        app_store_id IS NULL OR (
            app_store_id = btrim(app_store_id)
            AND app_store_id ~ '^[0-9]{1,20}$'
        )
    );

ALTER TABLE app_profiles
    DROP CONSTRAINT IF EXISTS app_profiles_android_app_id_valid,
    ADD CONSTRAINT app_profiles_android_app_id_valid CHECK (
        android_app_id IS NULL OR (
            android_app_id = lower(btrim(android_app_id))
            AND android_app_id ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
        )
    );

UPDATE app_profiles
   SET app_store_id = COALESCE(app_store_id, '6816765214'),
       android_app_id = COALESCE(android_app_id, 'com.vozgymxl.fitness.app'),
       updated_at = now()
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND (app_store_id IS NULL OR android_app_id IS NULL);

COMMIT;
