-- SCRIPT PARA MODIFICACIONES
--
-- Migracion idempotente de PostgreSQL. Debe aplicarse con respaldo previo en
-- produccion.
--
-- Extiende app_push_topics para separar los temas FCM por plataforma
-- (android/ios). Cada tema global existente se conserva con platform='all' y
-- se agregan sus variantes android e ios, sin romper la suscripcion vigente.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM information_schema.tables
         WHERE table_schema = current_schema()
           AND table_name = 'app_push_topics'
    ) THEN
        RETURN;
    END IF;

    IF EXISTS (
        SELECT 1
          FROM information_schema.columns
         WHERE table_schema = current_schema()
           AND table_name = 'app_push_topics'
           AND column_name = 'platform'
    ) THEN
        RETURN;
    END IF;

    ALTER TABLE app_push_topics ADD COLUMN platform text;

    UPDATE app_push_topics
       SET platform = 'all'
     WHERE platform IS NULL;

    ALTER TABLE app_push_topics
        DROP CONSTRAINT IF EXISTS app_push_topics_pkey;

    INSERT INTO app_push_topics (
        appid, language, platform, topic_code, created_at, updated_at
    )
    SELECT appid,
           language,
           platforms.platform,
           substr(topic_code, 1, 191) || '_' || platforms.platform,
           created_at,
           updated_at
      FROM app_push_topics
     CROSS JOIN (
         SELECT 'android' AS platform
         UNION ALL
         SELECT 'ios'
     ) AS platforms
     WHERE app_push_topics.platform = 'all';

    ALTER TABLE app_push_topics
        ALTER COLUMN platform SET NOT NULL,
        ADD CONSTRAINT app_push_topics_pkey
            PRIMARY KEY (appid, language, platform),
        ADD CONSTRAINT app_push_topics_platform_valid
            CHECK (platform IN ('all', 'android', 'ios'));
END;
$$;

INSERT INTO app_push_topics (appid, language, platform, topic_code)
VALUES
    ('com.vozgymxl.fitness.app', 'es', 'all', 'vozgymxl_global_es'),
    ('com.vozgymxl.fitness.app', 'es', 'android', 'vozgymxl_global_es_android'),
    ('com.vozgymxl.fitness.app', 'es', 'ios', 'vozgymxl_global_es_ios'),
    ('com.vozgymxl.fitness.app', 'en', 'all', 'vozgymxl_global_en'),
    ('com.vozgymxl.fitness.app', 'en', 'android', 'vozgymxl_global_en_android'),
    ('com.vozgymxl.fitness.app', 'en', 'ios', 'vozgymxl_global_en_ios'),
    ('com.vozgymxl.fitness.app', 'pt', 'all', 'vozgymxl_global_pt'),
    ('com.vozgymxl.fitness.app', 'pt', 'android', 'vozgymxl_global_pt_android'),
    ('com.vozgymxl.fitness.app', 'pt', 'ios', 'vozgymxl_global_pt_ios'),
    ('com.vozgymxl.fitness.app', 'it', 'all', 'vozgymxl_global_it'),
    ('com.vozgymxl.fitness.app', 'it', 'android', 'vozgymxl_global_it_android'),
    ('com.vozgymxl.fitness.app', 'it', 'ios', 'vozgymxl_global_it_ios'),
    ('com.vozgymxl.fitness.app', 'fr', 'all', 'vozgymxl_global_fr'),
    ('com.vozgymxl.fitness.app', 'fr', 'android', 'vozgymxl_global_fr_android'),
    ('com.vozgymxl.fitness.app', 'fr', 'ios', 'vozgymxl_global_fr_ios'),
    ('com.vozgymxl.fitness.app', 'de', 'all', 'vozgymxl_global_de'),
    ('com.vozgymxl.fitness.app', 'de', 'android', 'vozgymxl_global_de_android'),
    ('com.vozgymxl.fitness.app', 'de', 'ios', 'vozgymxl_global_de_ios'),
    ('com.vozgymxl.fitness.app', 'ru', 'all', 'vozgymxl_global_ru'),
    ('com.vozgymxl.fitness.app', 'ru', 'android', 'vozgymxl_global_ru_android'),
    ('com.vozgymxl.fitness.app', 'ru', 'ios', 'vozgymxl_global_ru_ios'),
    ('com.vozgymxl.fitness.app', 'uk', 'all', 'vozgymxl_global_uk'),
    ('com.vozgymxl.fitness.app', 'uk', 'android', 'vozgymxl_global_uk_android'),
    ('com.vozgymxl.fitness.app', 'uk', 'ios', 'vozgymxl_global_uk_ios'),
    ('com.vozgymxl.fitness.app', 'pl', 'all', 'vozgymxl_global_pl'),
    ('com.vozgymxl.fitness.app', 'pl', 'android', 'vozgymxl_global_pl_android'),
    ('com.vozgymxl.fitness.app', 'pl', 'ios', 'vozgymxl_global_pl_ios'),
    ('com.vozgymxl.fitness.app', 'nl', 'all', 'vozgymxl_global_nl'),
    ('com.vozgymxl.fitness.app', 'nl', 'android', 'vozgymxl_global_nl_android'),
    ('com.vozgymxl.fitness.app', 'nl', 'ios', 'vozgymxl_global_nl_ios'),
    ('com.vozgymxl.fitness.app', 'tr', 'all', 'vozgymxl_global_tr'),
    ('com.vozgymxl.fitness.app', 'tr', 'android', 'vozgymxl_global_tr_android'),
    ('com.vozgymxl.fitness.app', 'tr', 'ios', 'vozgymxl_global_tr_ios'),
    ('com.vozgymxl.fitness.app', 'id', 'all', 'vozgymxl_global_id'),
    ('com.vozgymxl.fitness.app', 'id', 'android', 'vozgymxl_global_id_android'),
    ('com.vozgymxl.fitness.app', 'id', 'ios', 'vozgymxl_global_id_ios'),
    ('com.vozgymxl.fitness.app', 'vi', 'all', 'vozgymxl_global_vi'),
    ('com.vozgymxl.fitness.app', 'vi', 'android', 'vozgymxl_global_vi_android'),
    ('com.vozgymxl.fitness.app', 'vi', 'ios', 'vozgymxl_global_vi_ios'),
    ('com.vozgymxl.fitness.app', 'ar', 'all', 'vozgymxl_global_ar'),
    ('com.vozgymxl.fitness.app', 'ar', 'android', 'vozgymxl_global_ar_android'),
    ('com.vozgymxl.fitness.app', 'ar', 'ios', 'vozgymxl_global_ar_ios'),
    ('com.vozgymxl.fitness.app', 'bn', 'all', 'vozgymxl_global_bn'),
    ('com.vozgymxl.fitness.app', 'bn', 'android', 'vozgymxl_global_bn_android'),
    ('com.vozgymxl.fitness.app', 'bn', 'ios', 'vozgymxl_global_bn_ios'),
    ('com.vozgymxl.fitness.app', 'hi', 'all', 'vozgymxl_global_hi'),
    ('com.vozgymxl.fitness.app', 'hi', 'android', 'vozgymxl_global_hi_android'),
    ('com.vozgymxl.fitness.app', 'hi', 'ios', 'vozgymxl_global_hi_ios'),
    ('com.vozgymxl.fitness.app', 'ja', 'all', 'vozgymxl_global_ja'),
    ('com.vozgymxl.fitness.app', 'ja', 'android', 'vozgymxl_global_ja_android'),
    ('com.vozgymxl.fitness.app', 'ja', 'ios', 'vozgymxl_global_ja_ios'),
    ('com.vozgymxl.fitness.app', 'ko', 'all', 'vozgymxl_global_ko'),
    ('com.vozgymxl.fitness.app', 'ko', 'android', 'vozgymxl_global_ko_android'),
    ('com.vozgymxl.fitness.app', 'ko', 'ios', 'vozgymxl_global_ko_ios'),
    ('com.vozgymxl.fitness.app', 'ur', 'all', 'vozgymxl_global_ur'),
    ('com.vozgymxl.fitness.app', 'ur', 'android', 'vozgymxl_global_ur_android'),
    ('com.vozgymxl.fitness.app', 'ur', 'ios', 'vozgymxl_global_ur_ios'),
    ('com.vozgymxl.fitness.app', 'zh', 'all', 'vozgymxl_global_zh'),
    ('com.vozgymxl.fitness.app', 'zh', 'android', 'vozgymxl_global_zh_android'),
    ('com.vozgymxl.fitness.app', 'zh', 'ios', 'vozgymxl_global_zh_ios')
ON CONFLICT (appid, language, platform) DO NOTHING;

COMMIT;
