-- SCRIPT PARA MODIFICACIONES

-- Agrega el vencimiento opcional del acceso completo legado en app_users.
-- NULL significa que el acceso concedido por fullaccess no vence.
-- Es idempotente y debe aplicarse con respaldo previo en produccion.

BEGIN;

-- Registro push opcional por cuenta. Las cuentas existentes conservan NULL en
-- todas las columnas hasta que la app las informe durante un enrolamiento.
ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS push_provider text
    CHECK (push_provider IS NULL OR push_provider IN ('fcm'));

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS push_token_type text
    CHECK (push_token_type IS NULL OR push_token_type IN ('fid', 'fcm'));

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS push_token text
    CHECK (push_token IS NULL OR char_length(push_token) <= 4096);

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS push_enabled boolean;

COMMIT;
