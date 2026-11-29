-- Extensión de compras y actividad de VozGymXL para PostgreSQL 13 o superior.
--
-- Ejecutar una sola vez sobre una base que ya tiene el modelo creado con
-- script_creacion.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_compras_en_tienda.sql
--
-- El script es idempotente: usa CREATE TABLE/INDEX IF NOT EXISTS y puede
-- ejecutarse de nuevo sin borrar datos. No modifica app_users ni
-- verification_codes.

BEGIN;

-- ---------------------------------------------------------------------------
-- Derecho comercial vigente por usuario
-- ---------------------------------------------------------------------------
-- Monthly, annual y lifetime son filas independientes. La consulta elige
-- lifetime, luego annual y luego monthly cuando hay más de un derecho activo.
CREATE TABLE IF NOT EXISTS app_entitlements (
    appid              text        NOT NULL,
    email              text        NOT NULL,
    entitlement_type   text        NOT NULL,
    status             text        NOT NULL,
    source             text        NOT NULL,
    product_id         text        NOT NULL DEFAULT '',
    provider_reference text        NOT NULL DEFAULT '',
    active_until       timestamptz,
    grace_until        timestamptz,
    provider_status    text        NOT NULL DEFAULT '',
    environment        text        NOT NULL DEFAULT 'production',
    original_transaction_id text   NOT NULL DEFAULT '',
    base_plan_id       text        NOT NULL DEFAULT '',
    auto_renewing      boolean     NOT NULL DEFAULT false,
    last_event_at      timestamptz NOT NULL,
    created_at         timestamptz NOT NULL DEFAULT now(),
    updated_at         timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, email, entitlement_type),
    CONSTRAINT app_entitlements_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_entitlements_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_entitlements_type_valid CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_entitlements_status_valid CHECK (
        status IN ('pending', 'active', 'grace', 'expired', 'cancelled', 'refunded', 'failed')
    ),
    CONSTRAINT app_entitlements_source_valid CHECK (
        source IN ('legacy', 'manual', 'google_play', 'app_store')
    ),
    CONSTRAINT app_entitlements_product_length CHECK (char_length(product_id) <= 200),
    CONSTRAINT app_entitlements_reference_length CHECK (char_length(provider_reference) <= 255),
    CONSTRAINT app_entitlements_provider_status_length CHECK (char_length(provider_status) <= 80),
    CONSTRAINT app_entitlements_original_transaction_length CHECK (char_length(original_transaction_id) <= 255),
    CONSTRAINT app_entitlements_base_plan_length CHECK (char_length(base_plan_id) <= 80),
    CONSTRAINT app_entitlements_environment_valid CHECK (environment IN ('production', 'sandbox')),
    CONSTRAINT app_entitlements_subscription_deadline CHECK (
        entitlement_type NOT IN ('monthly', 'annual')
        OR status IN ('pending', 'failed', 'expired')
        OR active_until IS NOT NULL
    ),
    CONSTRAINT app_entitlements_grace_order CHECK (
        grace_until IS NULL OR active_until IS NULL OR grace_until >= active_until
    ),
    CONSTRAINT app_entitlements_legacy_lifetime CHECK (
        source <> 'legacy' OR entitlement_type = 'lifetime'
    )
);

CREATE INDEX IF NOT EXISTS app_entitlements_status_idx
    ON app_entitlements (status, active_until, grace_until);

-- ---------------------------------------------------------------------------
-- Historial idempotente de eventos de pago
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_payment_events (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid                   text        NOT NULL,
    email                   text        NOT NULL,
    event_id                text        NOT NULL,
    provider                text        NOT NULL,
    provider_transaction_id text        NOT NULL,
    product_id              text        NOT NULL DEFAULT '',
    entitlement_type        text        NOT NULL,
    status                  text        NOT NULL,
    occurred_at             timestamptz NOT NULL,
    period_start            timestamptz,
    period_end              timestamptz,
    grace_until             timestamptz,
    provider_status         text        NOT NULL DEFAULT '',
    environment             text        NOT NULL DEFAULT 'production',
    original_transaction_id text        NOT NULL DEFAULT '',
    base_plan_id            text        NOT NULL DEFAULT '',
    auto_renewing           boolean     NOT NULL DEFAULT false,
    restored                boolean     NOT NULL DEFAULT false,
    linked_transaction_id   text        NOT NULL DEFAULT '',
    created_at              timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_payment_events_event_key UNIQUE (appid, email, event_id),
    CONSTRAINT app_payment_events_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_payment_events_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_payment_events_event_length CHECK (char_length(event_id) BETWEEN 1 AND 160),
    CONSTRAINT app_payment_events_provider_valid CHECK (
        provider IN ('legacy', 'manual', 'google_play', 'app_store')
    ),
    CONSTRAINT app_payment_events_transaction_length CHECK (char_length(provider_transaction_id) BETWEEN 1 AND 255),
    CONSTRAINT app_payment_events_product_length CHECK (char_length(product_id) <= 200),
    CONSTRAINT app_payment_events_type_valid CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_payment_events_status_valid CHECK (
        status IN ('pending', 'active', 'grace', 'billing_retry', 'on_hold', 'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed')
    ),
    CONSTRAINT app_payment_events_period_order CHECK (
        period_start IS NULL OR period_end IS NULL OR period_start <= period_end
    ),
    CONSTRAINT app_payment_events_grace_order CHECK (
        grace_until IS NULL OR period_end IS NULL OR grace_until >= period_end
    ),
    CONSTRAINT app_payment_events_legacy_lifetime CHECK (
        provider <> 'legacy' OR entitlement_type = 'lifetime'
    ),
    CONSTRAINT app_payment_events_provider_status_length CHECK (char_length(provider_status) <= 80),
    CONSTRAINT app_payment_events_environment_valid CHECK (environment IN ('production', 'sandbox')),
    CONSTRAINT app_payment_events_original_transaction_length CHECK (char_length(original_transaction_id) <= 255),
    CONSTRAINT app_payment_events_base_plan_length CHECK (char_length(base_plan_id) <= 80),
    CONSTRAINT app_payment_events_linked_transaction_length CHECK (char_length(linked_transaction_id) <= 255)
);

CREATE INDEX IF NOT EXISTS app_payment_events_user_time_idx
    ON app_payment_events (appid, email, occurred_at DESC);

-- ---------------------------------------------------------------------------
-- Propiedad única de una compra de tienda
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_purchase_owners (
    appid                   text        NOT NULL,
    provider                text        NOT NULL,
    environment             text        NOT NULL,
    original_transaction_id text        NOT NULL,
    email                   text        NOT NULL,
    latest_transaction_id   text        NOT NULL DEFAULT '',
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, provider, environment, original_transaction_id),
    CONSTRAINT app_purchase_owners_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_purchase_owners_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_purchase_owners_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_purchase_owners_original_length CHECK (
        char_length(original_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_purchase_owners_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_purchase_owners_latest_length CHECK (
        char_length(latest_transaction_id) <= 255
    )
);

CREATE INDEX IF NOT EXISTS app_purchase_owners_user_idx
    ON app_purchase_owners (appid, email);

-- ---------------------------------------------------------------------------
-- Webhooks recibidos antes de que exista un derecho asociado
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_pending_notifications (
    provider                text        NOT NULL,
    provider_event_id       text        NOT NULL,
    original_transaction_id text        NOT NULL,
    payload                 jsonb       NOT NULL,
    attempts                integer     NOT NULL DEFAULT 0,
    next_retry_at           timestamptz NOT NULL,
    last_error              text        NOT NULL DEFAULT '',
    status                  text        NOT NULL DEFAULT 'pending',
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (provider, provider_event_id),
    CONSTRAINT app_pending_notifications_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_pending_notifications_event_length CHECK (
        char_length(provider_event_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_pending_notifications_original_length CHECK (
        char_length(original_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_pending_notifications_attempts_valid CHECK (attempts >= 0),
    CONSTRAINT app_pending_notifications_status_valid CHECK (
        status IN ('pending', 'failed')
    ),
    CONSTRAINT app_pending_notifications_error_length CHECK (
        char_length(last_error) <= 2000
    )
);

CREATE INDEX IF NOT EXISTS app_pending_notifications_retry_idx
    ON app_pending_notifications (status, next_retry_at);

-- ---------------------------------------------------------------------------
-- Rotación de la reconciliación periódica con las tiendas
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_reconciliation_state (
    appid                   text        NOT NULL,
    provider                text        NOT NULL,
    environment             text        NOT NULL,
    original_transaction_id text        NOT NULL,
    last_checked_at         timestamptz NOT NULL,
    last_success_at         timestamptz,
    last_error              text        NOT NULL DEFAULT '',
    updated_at              timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, provider, environment, original_transaction_id),
    CONSTRAINT app_reconciliation_state_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_reconciliation_state_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_reconciliation_state_original_length CHECK (
        char_length(original_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_reconciliation_state_error_length CHECK (
        char_length(last_error) <= 2000
    )
);

CREATE INDEX IF NOT EXISTS app_reconciliation_state_due_idx
    ON app_reconciliation_state (last_checked_at);

-- ---------------------------------------------------------------------------
-- Cola de reconciliación dirigida; solo contiene compras que requieren
-- una consulta futura a la tienda.
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_reconciliation_jobs (
    appid                   text        NOT NULL,
    provider                text        NOT NULL,
    environment             text        NOT NULL,
    original_transaction_id text        NOT NULL,
    next_check_at           timestamptz NOT NULL,
    reason                  text        NOT NULL,
    attempts                integer     NOT NULL DEFAULT 0,
    last_error              text        NOT NULL DEFAULT '',
    status                  text        NOT NULL DEFAULT 'pending',
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, provider, environment, original_transaction_id),
    CONSTRAINT app_reconciliation_jobs_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_reconciliation_jobs_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_reconciliation_jobs_original_length CHECK (
        char_length(original_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_reconciliation_jobs_reason_length CHECK (
        char_length(reason) BETWEEN 1 AND 80
    ),
    CONSTRAINT app_reconciliation_jobs_attempts_valid CHECK (attempts >= 0),
    CONSTRAINT app_reconciliation_jobs_status_valid CHECK (
        status IN ('pending', 'failed')
    ),
    CONSTRAINT app_reconciliation_jobs_error_length CHECK (
        char_length(last_error) <= 2000
    )
);

CREATE INDEX IF NOT EXISTS app_reconciliation_jobs_due_idx
    ON app_reconciliation_jobs (status, next_check_at);

-- ---------------------------------------------------------------------------
-- Actividad de entrenamiento y ejercicios completados
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_exercise_events (
    id               bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid            text        NOT NULL,
    email            text        NOT NULL,
    plan_id          text        NOT NULL,
    exercise_id      text        NOT NULL,
    duration_seconds integer     NOT NULL DEFAULT 0,
    completed_at     timestamptz NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_exercise_events_identity_key UNIQUE (appid, email, plan_id, exercise_id, completed_at),
    CONSTRAINT app_exercise_events_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_exercise_events_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_exercise_events_plan_length CHECK (char_length(plan_id) BETWEEN 1 AND 160),
    CONSTRAINT app_exercise_events_exercise_length CHECK (char_length(exercise_id) BETWEEN 1 AND 160),
    CONSTRAINT app_exercise_events_duration_valid CHECK (duration_seconds BETWEEN 0 AND 86400)
);

CREATE INDEX IF NOT EXISTS app_exercise_events_user_time_idx
    ON app_exercise_events (appid, email, completed_at DESC);

COMMIT;
