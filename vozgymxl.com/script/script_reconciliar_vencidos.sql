-- Reparacion de movimientos de facturacion vencidos.
--
-- Ejecutar despues de script_alter.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 \
--       -f db/script_reconciliar_vencidos.sql
--
-- Es idempotente. Un reintento del webhook no ejecuta de nuevo la creacion del
-- movimiento porque el evento ya existe. Este script reconstruye los movimientos
-- "expired" faltantes desde app_payment_events.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM pg_constraint
         WHERE conname = 'app_billing_movements_action_valid'
           AND pg_get_constraintdef(oid) LIKE '%expired%'
    ) THEN
        RAISE EXCEPTION
            'Ejecute primero script_alter.sql: la restriccion no admite expired';
    END IF;
END;
$$;

INSERT INTO app_billing_movements (
    appid, email, payment_event_id, action, entitlement_type,
    amount_minor, currency, provider, provider_transaction_id,
    original_transaction_id, product_id, purchased_at, period_start,
    period_end, environment, language, restored, created_at
)
SELECT
    event.appid,
    event.email,
    event.event_id,
    'expired',
    event.entitlement_type,
    NULL,
    NULL,
    event.provider,
    event.provider_transaction_id,
    event.original_transaction_id,
    event.product_id,
    event.occurred_at,
    event.period_start,
    event.period_end,
    event.environment,
    COALESCE(NULLIF(btrim(account.applanguage), ''), 'en'),
    event.restored,
    event.created_at
  FROM app_payment_events AS event
  LEFT JOIN LATERAL (
      SELECT u.applanguage
        FROM app_users AS u
       WHERE u.appid = event.appid
         AND u.email = event.email
         AND u.deleted_at IS NULL
       ORDER BY u.updated_at DESC
       LIMIT 1
  ) AS account ON TRUE
  LEFT JOIN app_billing_movements AS movement
    ON movement.appid = event.appid
   AND movement.email = event.email
   AND movement.provider = event.provider
   AND movement.environment = event.environment
   AND movement.provider_transaction_id = event.provider_transaction_id
   AND movement.action = 'expired'
 WHERE event.status = 'expired'
   AND movement.id IS NULL
ON CONFLICT (
    appid, email, provider, environment, provider_transaction_id, action
) DO NOTHING;

SELECT count(*) AS movimientos_vencidos_pendientes
  FROM app_payment_events AS event
  LEFT JOIN app_billing_movements AS movement
    ON movement.appid = event.appid
   AND movement.email = event.email
   AND movement.provider = event.provider
   AND movement.environment = event.environment
   AND movement.provider_transaction_id = event.provider_transaction_id
   AND movement.action = 'expired'
 WHERE event.status = 'expired'
   AND movement.id IS NULL;

COMMIT;
