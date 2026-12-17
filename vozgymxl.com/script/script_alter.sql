-- SCRIPT PARA MODIFICACIONES

-- Agrega el vencimiento opcional del acceso completo legado en app_users.
-- NULL significa que el acceso concedido por fullaccess no vence.
-- Es idempotente y debe aplicarse con respaldo previo en produccion.

BEGIN;

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS fullaccess_expired timestamptz;

COMMIT;
