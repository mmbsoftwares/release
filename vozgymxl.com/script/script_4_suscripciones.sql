-- Historial de compras de VozGymXL para PostgreSQL 13 o superior.
--
-- Ejecutar despues de script_2_compras_en_tienda.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_4_suscripciones.sql
--
-- El script es idempotente. Solo guarda compras que el API ya confirmo con
-- Google Play o App Store; el importe es informado por la app y no habilita el
-- acceso comercial.

BEGIN;

CREATE TABLE IF NOT EXISTS app_purchase_history (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid                   text        NOT NULL,
    email                   text        NOT NULL,
    payment_event_id        text        NOT NULL,
    entitlement_type        text        NOT NULL,
    amount_minor            bigint      NOT NULL,
    currency                char(3)     NOT NULL,
    provider                text        NOT NULL,
    provider_transaction_id text        NOT NULL,
    original_transaction_id text        NOT NULL DEFAULT '',
    product_id              text        NOT NULL DEFAULT '',
    purchased_at            timestamptz NOT NULL,
    period_start            timestamptz,
    period_end              timestamptz,
    environment             text        NOT NULL DEFAULT 'production',
    language                char(2)     NOT NULL,
    restored                boolean     NOT NULL DEFAULT false,
    created_at              timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_purchase_history_transaction_key UNIQUE (
        appid, provider, environment, provider_transaction_id
    ),
    CONSTRAINT app_purchase_history_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_purchase_history_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_purchase_history_event_length CHECK (
        char_length(payment_event_id) BETWEEN 1 AND 160
    ),
    CONSTRAINT app_purchase_history_type_valid CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_purchase_history_amount_valid CHECK (
        amount_minor BETWEEN 1 AND 1000000000000
    ),
    CONSTRAINT app_purchase_history_currency_valid CHECK (
        currency ~ '^[A-Z]{3}$'
    ),
    CONSTRAINT app_purchase_history_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_purchase_history_transaction_length CHECK (
        char_length(provider_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_purchase_history_original_length CHECK (
        char_length(original_transaction_id) <= 255
    ),
    CONSTRAINT app_purchase_history_product_length CHECK (
        char_length(product_id) <= 200
    ),
    CONSTRAINT app_purchase_history_period_order CHECK (
        period_start IS NULL OR period_end IS NULL OR period_start <= period_end
    ),
    CONSTRAINT app_purchase_history_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_purchase_history_language_valid CHECK (
        language IN (
            'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
            'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
        )
    )
);

-- Compatibilidad con la primera version de esta tabla, que no guardaba el
-- idioma del correo. Las filas existentes conservan un valor valido.
ALTER TABLE app_purchase_history
    ADD COLUMN IF NOT EXISTS language char(2);
UPDATE app_purchase_history
   SET language = 'en'
 WHERE language IS NULL;
ALTER TABLE app_purchase_history
    ALTER COLUMN language SET DEFAULT 'en',
    ALTER COLUMN language SET NOT NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM pg_constraint
         WHERE conname = 'app_purchase_history_language_valid'
    ) THEN
        ALTER TABLE app_purchase_history
            ADD CONSTRAINT app_purchase_history_language_valid CHECK (
                language IN (
                    'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
                    'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
                )
            );
    END IF;
END;
$$;

CREATE INDEX IF NOT EXISTS app_purchase_history_user_time_idx
    ON app_purchase_history (appid, email, purchased_at DESC, id DESC);

CREATE TABLE IF NOT EXISTS app_billing_movements (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid                   text        NOT NULL,
    email                   text        NOT NULL,
    payment_event_id        text        NOT NULL,
    action                  text        NOT NULL,
    entitlement_type        text        NOT NULL,
    amount_minor            bigint      NOT NULL,
    currency                char(3)     NOT NULL,
    provider                text        NOT NULL,
    provider_transaction_id text        NOT NULL,
    original_transaction_id text        NOT NULL DEFAULT '',
    product_id              text        NOT NULL DEFAULT '',
    purchased_at            timestamptz NOT NULL,
    period_start            timestamptz,
    period_end              timestamptz,
    environment             text        NOT NULL DEFAULT 'production',
    language                char(2)     NOT NULL,
    restored                boolean     NOT NULL DEFAULT false,
    created_at              timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_billing_movements_key UNIQUE (
        appid, email, provider, environment, provider_transaction_id, action
    ),
    CONSTRAINT app_billing_movements_action_valid CHECK (
        action IN ('purchase', 'renewal', 'cancellation', 'refund', 'grace', 'other')
    ),
    CONSTRAINT app_billing_movements_amount_valid CHECK (amount_minor >= 0),
    CONSTRAINT app_billing_movements_currency_valid CHECK (currency ~ '^[A-Z]{3}$'),
    CONSTRAINT app_billing_movements_provider_valid CHECK (
        provider IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_billing_movements_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_billing_movements_language_valid CHECK (
        language IN (
            'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
            'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
        )
    )
);

CREATE INDEX IF NOT EXISTS app_billing_movements_user_time_idx
    ON app_billing_movements (appid, email, purchased_at DESC, id DESC);

-- Conserva el historial de compras de la version anterior como movimientos.
INSERT INTO app_billing_movements (
    appid, email, payment_event_id, action, entitlement_type, amount_minor,
    currency, provider, provider_transaction_id, original_transaction_id,
    product_id, purchased_at, period_start, period_end, environment, language,
    restored, created_at
)
SELECT appid, email, payment_event_id, 'purchase', entitlement_type, amount_minor,
       currency, provider, provider_transaction_id, original_transaction_id,
       product_id, purchased_at, period_start, period_end, environment, language,
       restored, created_at
  FROM app_purchase_history
ON CONFLICT (appid, email, provider, environment, provider_transaction_id, action) DO NOTHING;

COMMIT;
