-- SCRIPT PARA MODIFICACIONES
--
-- Agrega los perfiles publicos de aplicacion usados por los correos.
-- Es idempotente y debe aplicarse con respaldo previo en produccion.

BEGIN;

CREATE TABLE IF NOT EXISTS app_profiles (
    appid       text        PRIMARY KEY,
    name        text        NOT NULL,
    icon_url    text,
    support_url text,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_profiles_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_profiles_name_valid CHECK (
        name = btrim(name)
        AND char_length(name) BETWEEN 1 AND 120
        AND name !~ '[[:cntrl:]]'
    ),
    CONSTRAINT app_profiles_icon_url_valid CHECK (
        icon_url IS NULL OR (
            icon_url = btrim(icon_url)
            AND char_length(icon_url) BETWEEN 9 AND 2048
            AND icon_url ~ '^https://[^[:space:]]+$'
        )
    ),
    CONSTRAINT app_profiles_support_url_valid CHECK (
        support_url IS NULL OR (
            support_url = btrim(support_url)
            AND char_length(support_url) BETWEEN 9 AND 2048
            AND support_url ~ '^https://[^[:space:]]+$'
        )
    )
);

INSERT INTO app_profiles (appid, name, icon_url)
VALUES (
    'com.vozgymxl.fitness.app',
    'VozGymXL',
    'https://vozgymxl.com/assets/favicon.png'
)
ON CONFLICT (appid) DO NOTHING;


COMMIT;
