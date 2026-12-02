-- Extensión de seguridad de VozGymXL para PostgreSQL 13 o superior.
--
-- Ejecutar sobre una base que ya tiene el modelo base creado con
-- script_creacion.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_seguridad.sql
--
-- El script es idempotente y no modifica app_users ni verification_codes.

BEGIN;

CREATE TABLE IF NOT EXISTS app_code_request_limits (
    appid             text        NOT NULL,
    email             text        NOT NULL,
    window_started_at timestamptz NOT NULL,
    request_count     integer     NOT NULL DEFAULT 0,
    blocked_until     timestamptz,
    updated_at        timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, email),
    CONSTRAINT app_code_request_limits_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_code_request_limits_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_code_request_limits_count_valid CHECK (request_count >= 0)
);

CREATE TABLE IF NOT EXISTS app_enrollment_tickets (
    id              text        PRIMARY KEY,
    user_id         uuid        NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    appid           text        NOT NULL,
    email           text        NOT NULL,
    token_hash      text        NOT NULL UNIQUE,
    installation_id text        NOT NULL,
    platform        text        NOT NULL,
    app_version     text        NOT NULL DEFAULT '',
    expires_at      timestamptz NOT NULL,
    consumed_at     timestamptz,
    created_at      timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_enrollment_tickets_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_enrollment_tickets_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_enrollment_tickets_installation_format CHECK (
        installation_id = ''
        OR installation_id ~ '^[A-Za-z0-9._:-]{8,128}$'
    ),
    CONSTRAINT app_enrollment_tickets_platform_valid CHECK (
        platform = '' OR platform IN ('android', 'ios')
    ),
    CONSTRAINT app_enrollment_tickets_version_length CHECK (char_length(app_version) <= 50)
);

CREATE INDEX IF NOT EXISTS app_enrollment_tickets_user_idx
    ON app_enrollment_tickets (user_id, consumed_at, expires_at);

CREATE TABLE IF NOT EXISTS app_devices (
    id              text        PRIMARY KEY,
    user_id         uuid        NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    appid           text        NOT NULL,
    email           text        NOT NULL,
    installation_id text        NOT NULL,
    platform        text        NOT NULL,
    app_version     text        NOT NULL DEFAULT '',
    created_at      timestamptz NOT NULL DEFAULT now(),
    last_seen_at    timestamptz NOT NULL DEFAULT now(),
    revoked_at      timestamptz,

    CONSTRAINT app_devices_installation_key UNIQUE (appid, installation_id),
    CONSTRAINT app_devices_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_devices_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_devices_installation_format CHECK (
        installation_id ~ '^[A-Za-z0-9._:-]{8,128}$'
    ),
    CONSTRAINT app_devices_platform_valid CHECK (platform IN ('android', 'ios')),
    CONSTRAINT app_devices_version_length CHECK (char_length(app_version) <= 50)
);

CREATE INDEX IF NOT EXISTS app_devices_user_idx
    ON app_devices (user_id, revoked_at);

CREATE TABLE IF NOT EXISTS app_refresh_tokens (
    id         text        PRIMARY KEY,
    device_id  text        NOT NULL REFERENCES app_devices (id) ON DELETE CASCADE,
    token_hash text        NOT NULL UNIQUE,
    expires_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    revoked_at timestamptz
);

CREATE INDEX IF NOT EXISTS app_refresh_tokens_device_idx
    ON app_refresh_tokens (device_id, revoked_at, expires_at);

COMMIT;
