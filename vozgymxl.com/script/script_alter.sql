-- Alteraciones idempotentes para PostgreSQL 13 o superior.
--
-- Ejecutar con respaldo previo sobre una base creada con los scripts 1 a 4:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_alter.sql
--
-- Este script no modifica app_users ni elimina datos. Agrega la cuenta
-- comercial y la compra canónica que permiten unir varios correos de
-- enrolamiento a una misma compra de Google Play o App Store.

BEGIN;

-- ---------------------------------------------------------------------------
-- Cuenta comercial y vínculos con los correos de enrolamiento
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_billing_accounts (
    id            uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    appid         text        NOT NULL,
    provider      text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    primary_email text,
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_billing_accounts_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_billing_accounts_email_normalized CHECK (
        primary_email IS NULL
        OR (
            primary_email = lower(btrim(primary_email))
            AND position('@' IN primary_email) > 1
            AND length(primary_email) <= 254
        )
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS app_billing_accounts_primary_email_key
    ON app_billing_accounts (appid, provider, primary_email)
    WHERE primary_email IS NOT NULL;

CREATE TABLE IF NOT EXISTS app_billing_account_users (
    billing_account_id uuid        NOT NULL REFERENCES app_billing_accounts (id) ON DELETE CASCADE,
    appid              text        NOT NULL,
    email              text        NOT NULL,
    provider           text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    created_at         timestamptz NOT NULL DEFAULT now(),
    revoked_at         timestamptz,

    PRIMARY KEY (billing_account_id, appid, email, provider),
    CONSTRAINT app_billing_account_users_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS app_billing_account_users_active_key
    ON app_billing_account_users (appid, email, provider)
    WHERE revoked_at IS NULL;

-- ---------------------------------------------------------------------------
-- Compra canónica y alias de identificadores de tienda
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_store_purchases (
    id                      uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    billing_account_id      uuid        REFERENCES app_billing_accounts (id) ON DELETE SET NULL,
    appid                   text        NOT NULL,
    provider                text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment             text        NOT NULL CHECK (environment IN ('production', 'sandbox')),
    entitlement_type        text        NOT NULL CHECK (entitlement_type IN ('monthly', 'annual', 'lifetime')),
    status                  text        NOT NULL CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    ),
    product_id              text        NOT NULL DEFAULT '',
    provider_reference      text        NOT NULL DEFAULT '',
    original_transaction_id text        NOT NULL DEFAULT '',
    active_until            timestamptz,
    grace_until             timestamptz,
    provider_status         text        NOT NULL DEFAULT '',
    base_plan_id            text        NOT NULL DEFAULT '',
    auto_renewing           boolean     NOT NULL DEFAULT false,
    last_event_at           timestamptz NOT NULL,
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_store_purchases_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    )
);

CREATE INDEX IF NOT EXISTS app_store_purchases_account_idx
    ON app_store_purchases (billing_account_id, appid, provider);

CREATE TABLE IF NOT EXISTS app_store_purchase_identifiers (
    appid             text        NOT NULL,
    provider          text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment       text        NOT NULL CHECK (environment IN ('production', 'sandbox')),
    identifier_kind   text        NOT NULL CHECK (
        identifier_kind IN (
            'apple_original_transaction_id', 'google_purchase_token'
        )
    ),
    identifier_value  text        NOT NULL,
    store_purchase_id uuid        NOT NULL REFERENCES app_store_purchases (id) ON DELETE CASCADE,
    created_at        timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (
        appid, provider, environment, identifier_kind, identifier_value
    )
);

CREATE INDEX IF NOT EXISTS app_store_purchase_identifiers_purchase_idx
    ON app_store_purchase_identifiers (store_purchase_id);

-- ---------------------------------------------------------------------------
-- Columnas puente en las tablas comerciales existentes
-- ---------------------------------------------------------------------------
ALTER TABLE app_entitlements
    ADD COLUMN IF NOT EXISTS store_purchase_id uuid;
ALTER TABLE app_payment_events
    ADD COLUMN IF NOT EXISTS store_purchase_id uuid;
ALTER TABLE app_billing_movements
    ADD COLUMN IF NOT EXISTS store_purchase_id uuid;

CREATE INDEX IF NOT EXISTS app_entitlements_store_purchase_idx
    ON app_entitlements (store_purchase_id)
    WHERE store_purchase_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS app_payment_events_store_purchase_idx
    ON app_payment_events (store_purchase_id)
    WHERE store_purchase_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS app_billing_movements_store_purchase_idx
    ON app_billing_movements (store_purchase_id, purchased_at DESC, id DESC)
    WHERE store_purchase_id IS NOT NULL;

-- La tabla de eventos no reclamados se conserva para compatibilidad con datos
-- previos y para notificaciones que todavía no tienen un correo vinculado.
CREATE TABLE IF NOT EXISTS app_unclaimed_store_events (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    provider                text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment             text        NOT NULL CHECK (environment IN ('production', 'sandbox')),
    event_id                text        NOT NULL,
    transaction_key         text        NOT NULL,
    provider_transaction_id text        NOT NULL,
    product_id              text        NOT NULL DEFAULT '',
    base_plan_id            text        NOT NULL DEFAULT '',
    entitlement_type        text        NOT NULL CHECK (entitlement_type IN ('monthly', 'annual', 'lifetime')),
    status                  text        NOT NULL CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    ),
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

    CONSTRAINT app_unclaimed_store_events_provider_event_key UNIQUE (provider, event_id)
);

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_transaction_idx
    ON app_unclaimed_store_events (
        provider, environment, transaction_key, occurred_at
    );

-- ---------------------------------------------------------------------------
-- Backfill desde el modelo anterior
-- ---------------------------------------------------------------------------
WITH accounts AS (
    SELECT appid, provider, lower(email) AS email
      FROM app_purchase_owners
     WHERE provider IN ('google_play', 'app_store')
    UNION
    SELECT appid, source, lower(email)
      FROM app_entitlements
     WHERE source IN ('google_play', 'app_store')
    UNION
    SELECT appid, provider, lower(email)
      FROM app_payment_events
     WHERE provider IN ('google_play', 'app_store')
    UNION
    SELECT appid, provider, lower(email)
      FROM app_billing_movements
     WHERE provider IN ('google_play', 'app_store')
)
INSERT INTO app_billing_accounts (appid, provider, primary_email)
SELECT appid, provider, email
  FROM accounts
 WHERE email <> ''
ON CONFLICT (appid, provider, primary_email)
    WHERE primary_email IS NOT NULL
    DO NOTHING;

INSERT INTO app_billing_account_users (
    billing_account_id, appid, email, provider
)
SELECT id, appid, primary_email, provider
  FROM app_billing_accounts
 WHERE primary_email IS NOT NULL
ON CONFLICT (appid, email, provider)
    WHERE revoked_at IS NULL
    DO NOTHING;

WITH latest_entitlements AS (
    SELECT DISTINCT ON (appid, source, environment, original_transaction_id)
           appid, email, source, environment, original_transaction_id,
           entitlement_type, status, product_id, provider_reference,
           active_until, grace_until, provider_status, base_plan_id,
           auto_renewing, last_event_at
      FROM app_entitlements
     WHERE source IN ('google_play', 'app_store')
       AND original_transaction_id <> ''
     ORDER BY appid, source, environment, original_transaction_id,
              last_event_at DESC, email
)
INSERT INTO app_store_purchases (
    billing_account_id, appid, provider, environment, entitlement_type,
    status, product_id, provider_reference, original_transaction_id,
    active_until, grace_until, provider_status, base_plan_id, auto_renewing,
    last_event_at
)
SELECT account.id, e.appid, e.source, e.environment, e.entitlement_type,
       e.status, e.product_id, e.provider_reference, e.original_transaction_id,
       e.active_until, e.grace_until, e.provider_status, e.base_plan_id,
       e.auto_renewing, e.last_event_at
  FROM latest_entitlements AS e
  LEFT JOIN app_billing_accounts AS account
    ON account.appid = e.appid
   AND account.provider = e.source
   AND account.primary_email = e.email
 WHERE NOT EXISTS (
     SELECT 1
       FROM app_store_purchase_identifiers AS identifier
      WHERE identifier.appid = e.appid
        AND identifier.provider = e.source
        AND identifier.environment = e.environment
        AND identifier.identifier_kind = CASE e.source
            WHEN 'app_store' THEN 'apple_original_transaction_id'
            ELSE 'google_purchase_token'
        END
        AND identifier.identifier_value = e.original_transaction_id
 );

INSERT INTO app_store_purchase_identifiers (
    appid, provider, environment, identifier_kind, identifier_value,
    store_purchase_id
)
SELECT p.appid, p.provider, p.environment,
       CASE p.provider
           WHEN 'app_store' THEN 'apple_original_transaction_id'
           ELSE 'google_purchase_token'
       END,
       p.original_transaction_id, p.id
  FROM app_store_purchases AS p
 WHERE p.original_transaction_id <> ''
ON CONFLICT (
    appid, provider, environment, identifier_kind, identifier_value
) DO NOTHING;

WITH latest_events AS (
    SELECT DISTINCT ON (appid, provider, environment, original_transaction_id)
           appid, email, provider, environment, original_transaction_id,
           provider_transaction_id, product_id, entitlement_type, status,
           occurred_at, period_end, grace_until, provider_status,
           base_plan_id, auto_renewing
      FROM app_payment_events
     WHERE provider IN ('google_play', 'app_store')
       AND original_transaction_id <> ''
     ORDER BY appid, provider, environment, original_transaction_id,
              occurred_at DESC, id DESC
)
INSERT INTO app_store_purchases (
    billing_account_id, appid, provider, environment, entitlement_type,
    status, product_id, provider_reference, original_transaction_id,
    active_until, grace_until, provider_status, base_plan_id, auto_renewing,
    last_event_at
)
SELECT account.id, e.appid, e.provider, e.environment, e.entitlement_type,
       e.status, e.product_id, e.provider_transaction_id,
       e.original_transaction_id, e.period_end, e.grace_until,
       e.provider_status, e.base_plan_id, e.auto_renewing, e.occurred_at
  FROM latest_events AS e
  LEFT JOIN app_billing_accounts AS account
    ON account.appid = e.appid
   AND account.provider = e.provider
   AND account.primary_email = e.email
 WHERE NOT EXISTS (
     SELECT 1
       FROM app_store_purchase_identifiers AS identifier
      WHERE identifier.appid = e.appid
        AND identifier.provider = e.provider
        AND identifier.environment = e.environment
        AND identifier.identifier_kind = CASE e.provider
            WHEN 'app_store' THEN 'apple_original_transaction_id'
            ELSE 'google_purchase_token'
        END
        AND identifier.identifier_value = e.original_transaction_id
 );

INSERT INTO app_store_purchase_identifiers (
    appid, provider, environment, identifier_kind, identifier_value,
    store_purchase_id
)
SELECT p.appid, p.provider, p.environment,
       CASE p.provider
           WHEN 'app_store' THEN 'apple_original_transaction_id'
           ELSE 'google_purchase_token'
       END,
       p.original_transaction_id, p.id
  FROM app_store_purchases AS p
 WHERE p.original_transaction_id <> ''
ON CONFLICT (
    appid, provider, environment, identifier_kind, identifier_value
) DO NOTHING;

WITH latest_movements AS (
    SELECT DISTINCT ON (appid, provider, environment, original_transaction_id)
           appid, email, provider, environment, original_transaction_id,
           provider_transaction_id, product_id, entitlement_type,
           action, purchased_at, period_end
      FROM app_billing_movements
     WHERE provider IN ('google_play', 'app_store')
       AND original_transaction_id <> ''
     ORDER BY appid, provider, environment, original_transaction_id,
              purchased_at DESC, id DESC
)
INSERT INTO app_store_purchases (
    billing_account_id, appid, provider, environment, entitlement_type,
    status, product_id, provider_reference, original_transaction_id,
    active_until, last_event_at
)
SELECT account.id, m.appid, m.provider, m.environment, m.entitlement_type,
       CASE m.action
           WHEN 'cancellation' THEN 'cancelled'
           WHEN 'refund' THEN 'refunded'
           WHEN 'grace' THEN 'grace'
           WHEN 'pending' THEN 'pending'
           WHEN 'billing_retry' THEN 'billing_retry'
           WHEN 'on_hold' THEN 'on_hold'
           WHEN 'paused' THEN 'paused'
           WHEN 'expired' THEN 'expired'
           WHEN 'failed' THEN 'failed'
           ELSE 'active'
       END,
       m.product_id, m.provider_transaction_id, m.original_transaction_id,
       m.period_end, m.purchased_at
  FROM latest_movements AS m
  LEFT JOIN app_billing_accounts AS account
    ON account.appid = m.appid
   AND account.provider = m.provider
   AND account.primary_email = m.email
 WHERE NOT EXISTS (
     SELECT 1
       FROM app_store_purchase_identifiers AS identifier
      WHERE identifier.appid = m.appid
        AND identifier.provider = m.provider
        AND identifier.environment = m.environment
        AND identifier.identifier_kind = CASE m.provider
            WHEN 'app_store' THEN 'apple_original_transaction_id'
            ELSE 'google_purchase_token'
        END
        AND identifier.identifier_value = m.original_transaction_id
 );

INSERT INTO app_store_purchase_identifiers (
    appid, provider, environment, identifier_kind, identifier_value,
    store_purchase_id
)
SELECT p.appid, p.provider, p.environment,
       CASE p.provider
           WHEN 'app_store' THEN 'apple_original_transaction_id'
           ELSE 'google_purchase_token'
       END,
       p.original_transaction_id, p.id
  FROM app_store_purchases AS p
 WHERE p.original_transaction_id <> ''
ON CONFLICT (
    appid, provider, environment, identifier_kind, identifier_value
) DO NOTHING;

-- Google puede reemplazar una suscripción y entregar el token anterior en
-- linkedPurchaseToken. El token anterior queda como alias de la misma compra.
INSERT INTO app_store_purchase_identifiers (
    appid, provider, environment, identifier_kind, identifier_value,
    store_purchase_id
)
SELECT identifier.appid, identifier.provider, identifier.environment,
       identifier.identifier_kind, event.linked_transaction_id,
       identifier.store_purchase_id
  FROM app_payment_events AS event
  JOIN app_store_purchase_identifiers AS identifier
    ON identifier.appid = event.appid
   AND identifier.provider = event.provider
   AND identifier.environment = event.environment
   AND identifier.identifier_value = event.original_transaction_id
 WHERE event.provider = 'google_play'
   AND event.linked_transaction_id <> ''
ON CONFLICT (
    appid, provider, environment, identifier_kind, identifier_value
) DO NOTHING;

UPDATE app_entitlements AS entitlement
   SET store_purchase_id = identifier.store_purchase_id
  FROM app_store_purchase_identifiers AS identifier
 WHERE entitlement.store_purchase_id IS NULL
   AND entitlement.source IN ('google_play', 'app_store')
   AND identifier.appid = entitlement.appid
   AND identifier.provider = entitlement.source
   AND identifier.environment = entitlement.environment
   AND identifier.identifier_value = entitlement.original_transaction_id;

UPDATE app_payment_events AS event
   SET store_purchase_id = identifier.store_purchase_id
  FROM app_store_purchase_identifiers AS identifier
 WHERE event.store_purchase_id IS NULL
   AND event.provider IN ('google_play', 'app_store')
   AND identifier.appid = event.appid
   AND identifier.provider = event.provider
   AND identifier.environment = event.environment
   AND identifier.identifier_value = event.original_transaction_id;

UPDATE app_billing_movements AS movement
   SET store_purchase_id = identifier.store_purchase_id
  FROM app_store_purchase_identifiers AS identifier
 WHERE movement.store_purchase_id IS NULL
   AND movement.provider IN ('google_play', 'app_store')
   AND identifier.appid = movement.appid
   AND identifier.provider = movement.provider
   AND identifier.environment = movement.environment
   AND identifier.identifier_value = movement.original_transaction_id;

-- Evita movimientos duplicados antes de imponer la unicidad entre correos.
DELETE FROM app_billing_movements AS duplicate
 USING app_billing_movements AS keeper
 WHERE duplicate.store_purchase_id IS NOT NULL
   AND duplicate.store_purchase_id = keeper.store_purchase_id
   AND duplicate.provider = keeper.provider
   AND duplicate.environment = keeper.environment
   AND duplicate.provider_transaction_id = keeper.provider_transaction_id
   AND duplicate.action = keeper.action
   AND duplicate.id > keeper.id;

CREATE UNIQUE INDEX IF NOT EXISTS app_billing_movements_store_key
    ON app_billing_movements (
        store_purchase_id, provider, environment,
        provider_transaction_id, action
    )
    WHERE store_purchase_id IS NOT NULL;

COMMIT;
