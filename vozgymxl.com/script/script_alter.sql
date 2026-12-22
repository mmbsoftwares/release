-- SCRIPT PARA MODIFICACIONES
--
-- Migración idempotente de PostgreSQL. Debe aplicarse con respaldo previo en
-- producción.
--
-- Incorpora app_users.id_avatar (smallint nullable) y app_users.avatar_image
-- (bytea nullable, reservado para una imagen futura que el API todavía no lee
-- ni devuelve).

BEGIN;

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS id_avatar smallint;

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS avatar_image bytea;

COMMIT;
