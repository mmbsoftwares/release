-- Alteraciones de compatibilidad para bases PostgreSQL existentes.
--
-- Ejecutar despues de script_4_suscripciones.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_alter.sql
--
-- Es idempotente. Separa el derecho vigente por tienda para que una compra de
-- Google Play no sobrescriba una de App Store. Cada base de datos representa un
-- unico ambiente operativo (produccion o sandbox). Tambien actualiza la
-- restriccion de acciones de facturacion. La reparacion de movimientos
-- vencidos se ejecuta despues con script_reconciliar_vencidos.sql.

BEGIN;

ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS appversion varchar(10);

-- La clave anterior era (appid, email, entitlement_type). Se reemplaza sin
-- tocar las filas existentes para poder reconstruir una fila por tienda.
DO $$
DECLARE
    primary_key_name text;
BEGIN
    SELECT conname
      INTO primary_key_name
      FROM pg_constraint
     WHERE conrelid = 'app_entitlements'::regclass
       AND contype = 'p';

    IF primary_key_name IS NOT NULL THEN
        EXECUTE format(
            'ALTER TABLE app_entitlements DROP CONSTRAINT %I',
            primary_key_name
        );
    END IF;
END;
$$;

ALTER TABLE app_entitlements
    ADD CONSTRAINT app_entitlements_pkey
    PRIMARY KEY (appid, email, entitlement_type, source);

-- app_payment_events conserva todos los eventos. Se toma el ultimo evento de
-- cada cuenta, producto y tienda para restaurar los derechos que la
-- clave anterior habia sobrescrito.
INSERT INTO app_entitlements (
    appid, email, entitlement_type, status, source, product_id,
    provider_reference, active_until, grace_until, provider_status,
    environment, original_transaction_id, base_plan_id, auto_renewing,
    last_event_at
)
SELECT DISTINCT ON (
    appid, email, entitlement_type, provider
)
    appid, email, entitlement_type, status, provider, product_id,
    provider_transaction_id, period_end, grace_until, provider_status,
    environment, original_transaction_id, base_plan_id, auto_renewing,
    occurred_at
  FROM app_payment_events
 WHERE provider IN ('google_play', 'app_store')
 ORDER BY
    appid, email, entitlement_type, provider,
    occurred_at DESC, id DESC
ON CONFLICT (appid, email, entitlement_type, source)
DO UPDATE SET
    status = EXCLUDED.status,
    product_id = EXCLUDED.product_id,
    provider_reference = EXCLUDED.provider_reference,
    active_until = EXCLUDED.active_until,
    grace_until = EXCLUDED.grace_until,
    provider_status = EXCLUDED.provider_status,
    original_transaction_id = EXCLUDED.original_transaction_id,
    base_plan_id = EXCLUDED.base_plan_id,
    auto_renewing = EXCLUDED.auto_renewing,
    last_event_at = EXCLUDED.last_event_at,
    updated_at = now()
WHERE EXCLUDED.last_event_at >= app_entitlements.last_event_at;

-- Apple y Google usan "expired" como accion visible. Una base con la
-- restriccion anterior rechazaba ese valor y dejaba el webhook en 500 despues
-- de actualizar el evento y el derecho.
-- La restriccion se elimina primero porque la version vieja tampoco admite
-- "failed", que puede aparecer al normalizar filas historicas "other".
ALTER TABLE app_billing_movements
    DROP CONSTRAINT IF EXISTS app_billing_movements_action_valid;

UPDATE app_billing_movements AS movement
   SET action = 'failed'
 WHERE movement.action = 'other'
   AND NOT EXISTS (
       SELECT 1
         FROM app_billing_movements AS failed
        WHERE failed.appid = movement.appid
          AND failed.email = movement.email
          AND failed.provider = movement.provider
          AND failed.environment = movement.environment
          AND failed.provider_transaction_id = movement.provider_transaction_id
          AND failed.action = 'failed'
   );

DELETE FROM app_billing_movements
 WHERE action = 'other';

ALTER TABLE app_billing_movements
    ADD CONSTRAINT app_billing_movements_action_valid CHECK (
        action IN (
            'purchase', 'renewal', 'cancellation', 'refund', 'grace',
            'restored', 'pending', 'billing_retry', 'on_hold', 'paused',
            'expired', 'failed'
        )
    );

DROP INDEX IF EXISTS app_entitlements_scope_idx;
CREATE INDEX app_entitlements_scope_idx
    ON app_entitlements (appid, email, source);

COMMIT;
