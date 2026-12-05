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

ALTER TABLE app_purchase_history
    DROP CONSTRAINT IF EXISTS app_purchase_history_currency_valid;

ALTER TABLE app_purchase_history
    ALTER COLUMN currency DROP NOT NULL,
    ALTER COLUMN currency DROP DEFAULT,
    ALTER COLUMN currency TYPE text USING NULLIF(btrim(currency::text), '');

ALTER TABLE app_purchase_history
    ALTER COLUMN amount_minor DROP NOT NULL;

ALTER TABLE app_billing_movements
    DROP CONSTRAINT IF EXISTS app_billing_movements_currency_valid;

ALTER TABLE app_billing_movements
    ALTER COLUMN currency DROP NOT NULL,
    ALTER COLUMN currency DROP DEFAULT,
    ALTER COLUMN currency TYPE text USING NULLIF(btrim(currency::text), '');

ALTER TABLE app_billing_movements
    ALTER COLUMN amount_minor DROP NOT NULL;

COMMIT;
