-- Eliminacion definitiva de columnas y tablas retiradas del modelo actual.
-- Es idempotente y debe aplicarse con respaldo previo.

BEGIN;

ALTER TABLE app_users
    DROP COLUMN IF EXISTS purchase_account_id;

DROP TABLE IF EXISTS app_purchase_owners;
DROP TABLE IF EXISTS app_purchase_history;
DROP TABLE IF EXISTS app_pending_notifications;
DROP TABLE IF EXISTS app_reconciliation_state;
DROP TABLE IF EXISTS app_reconciliation_jobs;

COMMIT;
