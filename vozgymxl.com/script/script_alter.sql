-- SCRIPT PARA MODIFICACIONES
--
-- Amplia las acciones historicas de app_billing_movements y agrega el modelo
-- de atencion al cliente.
-- Es idempotente y debe aplicarse con respaldo previo en produccion.

BEGIN;

ALTER TABLE app_billing_movements
    DROP CONSTRAINT IF EXISTS app_billing_movements_action_valid;

ALTER TABLE app_billing_movements
    ADD CONSTRAINT app_billing_movements_action_valid CHECK (
        action IN (
            'purchase', 'renewal', 'cancellation', 'refund', 'grace',
            'revocation', 'restored', 'recovered', 'reactivated',
            'offer_redeemed', 'pending',
            'billing_retry', 'on_hold', 'paused', 'deferred', 'expired',
            'failed', 'refund_declined', 'refund_reversed',
            'price_change_confirmed', 'price_increase', 'renewal_extended',
            'renewal_extension'
        )
    );

-- ---------------------------------------------------------------------------
-- Atencion al cliente
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_support_ticket_categories (
    code       text        PRIMARY KEY,
    name       text        NOT NULL,
    sort_order integer     NOT NULL DEFAULT 10,
    active     boolean     NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_support_ticket_categories_code_valid CHECK (
        code = lower(btrim(code))
        AND code ~ '^[a-z][a-z0-9_]{1,49}$'
    ),
    CONSTRAINT app_support_ticket_categories_name_valid CHECK (
        name = btrim(name)
        AND char_length(name) BETWEEN 1 AND 120
        AND name !~ '[[:cntrl:]]'
    ),
    CONSTRAINT app_support_ticket_categories_sort_order_valid CHECK (
        sort_order BETWEEN 0 AND 10000
    )
);

INSERT INTO app_support_ticket_categories (code, name, sort_order)
VALUES
    ('consultation_suggestion', 'Consulta - Sugerencia', 10),
    ('complaint_failure_report', 'Reclamo - Reportar Falla', 20),
    ('billing_subscription', 'Pago y compras en la APP', 30)
ON CONFLICT (code) DO NOTHING;

UPDATE app_support_ticket_categories
   SET name = 'Pago y compras en la APP',
       updated_at = now()
 WHERE code = 'billing_subscription'
   AND name = 'Problema de cobro o suscripción';

CREATE TABLE IF NOT EXISTS app_support_tickets (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    appid           text        NOT NULL REFERENCES app_profiles (appid) ON DELETE RESTRICT,
    category_code   text        NOT NULL REFERENCES app_support_ticket_categories (code) ON DELETE RESTRICT,
    email           text        NOT NULL,
    language        char(2)     NOT NULL,
    request_text    text        NOT NULL,
    requested_at    timestamptz NOT NULL DEFAULT now(),
    status          text        NOT NULL DEFAULT 'open',
    resolution      text,
    resolution_text text,
    closed_at       timestamptz,
    updated_at      timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_support_tickets_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_support_tickets_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND char_length(email) <= 254
    ),
    CONSTRAINT app_support_tickets_language_valid CHECK (
        language IN (
            'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
            'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
        )
    ),
    CONSTRAINT app_support_tickets_request_length CHECK (
        request_text = btrim(request_text)
        AND char_length(request_text) BETWEEN 1 AND 500
    ),
    CONSTRAINT app_support_tickets_status_valid CHECK (
        status IN ('open', 'in_review', 'closed')
    ),
    CONSTRAINT app_support_tickets_resolution_valid CHECK (
        resolution IS NULL OR resolution IN ('accepted', 'rejected')
    ),
    CONSTRAINT app_support_tickets_resolution_state CHECK (
        (
            status = 'closed'
            AND resolution IS NOT NULL
            AND closed_at IS NOT NULL
        )
        OR (
            status IN ('open', 'in_review')
            AND resolution IS NULL
            AND closed_at IS NULL
        )
    ),
    CONSTRAINT app_support_tickets_rejection_reason CHECK (
        resolution IS NULL
        OR resolution <> 'rejected'
        OR resolution_text IS NOT NULL
    ),
    CONSTRAINT app_support_tickets_resolution_text CHECK (
        resolution_text IS NULL OR (
            resolution_text = btrim(resolution_text)
            AND char_length(resolution_text) BETWEEN 1 AND 2000
            AND status = 'closed'
        )
    ),
    CONSTRAINT app_support_tickets_closed_at_order CHECK (
        closed_at IS NULL OR closed_at >= requested_at
    ),
    CONSTRAINT app_support_tickets_updated_at_order CHECK (
        updated_at >= requested_at
    )
);

CREATE INDEX IF NOT EXISTS app_support_tickets_queue_idx
    ON app_support_tickets (status, requested_at, id);

CREATE INDEX IF NOT EXISTS app_support_tickets_account_idx
    ON app_support_tickets (appid, email, requested_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS app_support_tickets_category_idx
    ON app_support_tickets (category_code, status, requested_at, id);

COMMIT;
