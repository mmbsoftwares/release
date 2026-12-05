-- Alteraciones de compatibilidad para bases PostgreSQL existentes.
--
-- Ejecutar despues de script_4_suscripciones.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_alter.sql
--
-- Es idempotente. La moneda deja de tener formato obligatorio y tanto la moneda
-- como el importe pueden quedar en NULL cuando la tienda no informa el valor,
-- tanto en el historial vigente como en la tabla heredada de compras.

BEGIN;

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS appversion varchar(10);

COMMIT;
