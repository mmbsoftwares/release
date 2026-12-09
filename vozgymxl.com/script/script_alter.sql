-- Alteraciones idempotentes para bases PostgreSQL existentes.
-- No elimina datos: crea la tabla que conserva notificaciones verificadas
-- todavía sin propietario.

BEGIN;

CREATE TABLE IF NOT EXISTS app_unclaimed_store_events (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    provider                text        NOT NULL,
    environment             text        NOT NULL,
    event_id                text        NOT NULL,
    transaction_key         text        NOT NULL,
    provider_transaction_id text        NOT NULL,
    product_id              text        NOT NULL DEFAULT '',
    base_plan_id            text        NOT NULL DEFAULT '',
    entitlement_type        text        NOT NULL,
    status                  text        NOT NULL,
    provider_status         text        NOT NULL DEFAULT '',
    provider_subtype        text        NOT NULL DEFAULT '',
    occurred_at             timestamptz NOT NULL,
    period_start            timestamptz,
    period_end              timestamptz,
    grace_until             timestamptz,
    auto_renewing           boolean     NOT NULL DEFAULT false,
    restored                boolean     NOT NULL DEFAULT false,
    amount_minor            bigint,
    currency                text,
    claimed_appid           text,
    claimed_email           text,
    claimed_at              timestamptz,
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_unclaimed_store_events_key UNIQUE (provider, event_id),
    CONSTRAINT app_unclaimed_store_events_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_unclaimed_store_events_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_unclaimed_store_events_event_length CHECK (
        char_length(event_id) BETWEEN 1 AND 160
    ),
    CONSTRAINT app_unclaimed_store_events_key_length CHECK (
        char_length(transaction_key) BETWEEN 1 AND 128
    ),
    CONSTRAINT app_unclaimed_store_events_transaction_length CHECK (
        char_length(provider_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_unclaimed_store_events_type_valid CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_unclaimed_store_events_status_valid CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    ),
    CONSTRAINT app_unclaimed_store_events_amount_valid CHECK (
        amount_minor IS NULL OR amount_minor >= 0
    )
);

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_transaction_idx
    ON app_unclaimed_store_events (
        provider, environment, transaction_key, occurred_at
    );

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_claimed_idx
    ON app_unclaimed_store_events (claimed_at);

COMMIT;
