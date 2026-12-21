-- SCRIPT PARA MODIFICACIONES
--
-- Migración idempotente de PostgreSQL. Debe aplicarse con respaldo previo en
-- producción.
--
-- Amplía app_users.appversion a varchar(50) para conservar el valor completo
-- versionName+versionCode de APKs divididos por ABI.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM information_schema.tables
         WHERE table_schema = current_schema()
           AND table_name = 'app_users'
    ) THEN
        RETURN;
    END IF;

    IF EXISTS (
        SELECT 1
          FROM information_schema.columns
         WHERE table_schema = current_schema()
           AND table_name = 'app_users'
           AND column_name = 'appversion'
           AND character_maximum_length IS NOT NULL
           AND character_maximum_length < 50
    ) THEN
        ALTER TABLE app_users
            ALTER COLUMN appversion TYPE varchar(50);
    END IF;
END;
$$;

COMMIT;
