BEGIN;

ALTER TABLE app_entitlements
    DROP CONSTRAINT IF EXISTS app_entitlements_status_valid;

ALTER TABLE app_entitlements
    ADD CONSTRAINT app_entitlements_status_valid CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    );

COMMIT;
