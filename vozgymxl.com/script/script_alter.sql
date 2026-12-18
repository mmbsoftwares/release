-- SCRIPT PARA MODIFICACIONES
--
-- Agrega las cuentas de servicio de Firebase en app_profiles y la tabla de
-- temas push por aplicacion e idioma.
-- Es idempotente y debe aplicarse con respaldo previo en produccion.

BEGIN;

ALTER TABLE app_profiles
    ADD COLUMN IF NOT EXISTS firebase_service_accounts jsonb DEFAULT NULL;

CREATE TABLE IF NOT EXISTS app_push_topics (
    appid       text        NOT NULL REFERENCES app_profiles (appid) ON DELETE CASCADE,
    language    text        NOT NULL,
    topic_code  text        NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, language),
    CONSTRAINT app_push_topics_topic_key UNIQUE (appid, topic_code),
    CONSTRAINT app_push_topics_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_push_topics_language_valid CHECK (
        language = lower(btrim(language))
        AND language ~ '^[a-z]{2}$'
    ),
    CONSTRAINT app_push_topics_code_valid CHECK (
        topic_code = lower(btrim(topic_code))
        AND topic_code ~ '^[a-z0-9][a-z0-9._-]{1,199}$'
    )
);

INSERT INTO app_push_topics (appid, language, topic_code)
VALUES
    ('com.vozgymxl.fitness.app', 'es', 'vozgymxl_global_es'),
    ('com.vozgymxl.fitness.app', 'en', 'vozgymxl_global_en'),
    ('com.vozgymxl.fitness.app', 'pt', 'vozgymxl_global_pt'),
    ('com.vozgymxl.fitness.app', 'it', 'vozgymxl_global_it'),
    ('com.vozgymxl.fitness.app', 'fr', 'vozgymxl_global_fr'),
    ('com.vozgymxl.fitness.app', 'de', 'vozgymxl_global_de'),
    ('com.vozgymxl.fitness.app', 'ru', 'vozgymxl_global_ru'),
    ('com.vozgymxl.fitness.app', 'uk', 'vozgymxl_global_uk'),
    ('com.vozgymxl.fitness.app', 'pl', 'vozgymxl_global_pl'),
    ('com.vozgymxl.fitness.app', 'nl', 'vozgymxl_global_nl'),
    ('com.vozgymxl.fitness.app', 'tr', 'vozgymxl_global_tr'),
    ('com.vozgymxl.fitness.app', 'id', 'vozgymxl_global_id'),
    ('com.vozgymxl.fitness.app', 'vi', 'vozgymxl_global_vi'),
    ('com.vozgymxl.fitness.app', 'ar', 'vozgymxl_global_ar'),
    ('com.vozgymxl.fitness.app', 'bn', 'vozgymxl_global_bn'),
    ('com.vozgymxl.fitness.app', 'hi', 'vozgymxl_global_hi'),
    ('com.vozgymxl.fitness.app', 'ja', 'vozgymxl_global_ja'),
    ('com.vozgymxl.fitness.app', 'ko', 'vozgymxl_global_ko'),
    ('com.vozgymxl.fitness.app', 'ur', 'vozgymxl_global_ur'),
    ('com.vozgymxl.fitness.app', 'zh', 'vozgymxl_global_zh')
ON CONFLICT (appid, language) DO NOTHING;

COMMIT;
