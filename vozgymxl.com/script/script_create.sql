-- Esquema completo de VozGymXL para PostgreSQL 13 o superior.
--
-- Este script construye una base nueva. Es idempotente para una base que ya
-- tiene este mismo modelo, pero no migra tablas existentes con una definicion
-- anterior. Para cambios posteriores se usa db/script_alter.sql.
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_create.sql

BEGIN;

-- ---------------------------------------------------------------------------
-- Usuarios registrados desde POST /api/app
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_users (
    id                  uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    appid               text        NOT NULL,
    applanguage         text        NOT NULL DEFAULT 'en',
    appversion          varchar(50),
    id_avatar           smallint,
    avatar_image        bytea,
    email               text        NOT NULL,
    name                text        NOT NULL,
    sex                 text        NOT NULL,
    age                 smallint    NOT NULL,
    experience          text        NOT NULL,
    device_country      text,
    device_os           text        NOT NULL,
    device_os_version   text,
    provider_id         text,
    fullaccess          smallint    NOT NULL DEFAULT 0,
    fullaccess_expired  timestamptz,
    push_provider       text,
    push_token_type     text,
    push_token          text,
    push_enabled        boolean,
    terms_accepted      boolean     NOT NULL DEFAULT false,
    terms_accepted_at   timestamptz,
    email_verified      boolean     NOT NULL DEFAULT false,
    email_verified_at   timestamptz,
    last_registered_at  timestamptz NOT NULL DEFAULT now(),
    origin_ip           inet,
    user_agent          text,
    created_at          timestamptz NOT NULL DEFAULT now(),
    updated_at          timestamptz NOT NULL DEFAULT now(),
    deleted_at          timestamptz,

    CONSTRAINT app_users_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_users_applanguage_valid CHECK (applanguage IN (
        'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
        'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
    )),
    CONSTRAINT app_users_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_users_name_length CHECK (char_length(name) BETWEEN 2 AND 60),
    CONSTRAINT app_users_sex_valid CHECK (sex IN ('male', 'female', 'other')),
    CONSTRAINT app_users_age_sane CHECK (age BETWEEN 1 AND 120),
    CONSTRAINT app_users_experience_valid CHECK (
        experience IN ('beginner', 'intermediate', 'advanced')
    ),
    CONSTRAINT app_users_device_country_valid CHECK (
        device_country IS NULL OR device_country ~ '^[A-Z]{2}$'
    ),
    CONSTRAINT app_users_device_os_valid CHECK (device_os IN ('android', 'ios')),
    CONSTRAINT app_users_device_os_version_length CHECK (
        device_os_version IS NULL OR char_length(device_os_version) <= 40
    ),
    CONSTRAINT app_users_provider_valid CHECK (
        provider_id IS NULL OR provider_id IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_users_fullaccess_valid CHECK (
        fullaccess IN (0, 1)
    ),
    CONSTRAINT app_users_push_provider_valid CHECK (
        push_provider IS NULL OR push_provider IN ('fcm')
    ),
    CONSTRAINT app_users_push_token_type_valid CHECK (
        push_token_type IS NULL OR push_token_type IN ('fid', 'fcm')
    ),
    CONSTRAINT app_users_push_token_length CHECK (
        push_token IS NULL OR char_length(push_token) <= 4096
    ),
    CONSTRAINT app_users_terms_consistency CHECK (
        NOT terms_accepted OR terms_accepted_at IS NOT NULL
    ),
    CONSTRAINT app_users_verified_consistency CHECK (
        NOT email_verified OR email_verified_at IS NOT NULL
    )
);

-- La cuenta de enrolamiento se identifica por aplicacion, correo y tienda.
-- Un correo suprimido puede volver a registrarse.
CREATE UNIQUE INDEX IF NOT EXISTS app_users_app_email_provider_active_key
    ON app_users (appid, email, COALESCE(provider_id, ''))
    WHERE deleted_at IS NULL;

CREATE INDEX IF NOT EXISTS app_users_email_idx
    ON app_users (email);

-- ---------------------------------------------------------------------------
-- Respaldo vigente de entrenamientos por cuenta
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_training_backups (
    user_id      uuid        PRIMARY KEY REFERENCES app_users (id) ON DELETE CASCADE,
    payload_gzip bytea       NOT NULL,
    gzip_size_kb integer     NOT NULL DEFAULT 0,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_training_backups_gzip_size CHECK (
        gzip_size_kb >= 0
    )
);

-- ---------------------------------------------------------------------------
-- Codigos de verificacion enviados por correo
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS verification_codes (
    id             bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id        uuid        NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    code_hash      text        NOT NULL,
    sent_at        timestamptz NOT NULL DEFAULT now(),
    expires_at     timestamptz NOT NULL,
    attempts       smallint    NOT NULL DEFAULT 0,
    max_attempts   smallint    NOT NULL DEFAULT 5,
    consumed_at    timestamptz,
    invalidated_at timestamptz,

    CONSTRAINT verification_codes_hash_format CHECK (code_hash ~ '^[0-9a-f]{64}$'),
    CONSTRAINT verification_codes_window_valid CHECK (expires_at > sent_at),
    CONSTRAINT verification_codes_max_attempts_valid CHECK (
        max_attempts BETWEEN 1 AND 10
    ),
    CONSTRAINT verification_codes_attempts_valid CHECK (
        attempts BETWEEN 0 AND max_attempts
    ),
    CONSTRAINT verification_codes_terminal_exclusive CHECK (
        consumed_at IS NULL OR invalidated_at IS NULL
    )
);

CREATE UNIQUE INDEX IF NOT EXISTS verification_codes_active_key
    ON verification_codes (user_id)
    WHERE consumed_at IS NULL AND invalidated_at IS NULL;

CREATE INDEX IF NOT EXISTS verification_codes_expiry_idx
    ON verification_codes (expires_at);

-- ---------------------------------------------------------------------------
-- Derechos comerciales y proyeccion compatible por tienda
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_entitlements (
    appid                   text        NOT NULL,
    email                   text        NOT NULL,
    entitlement_type        text        NOT NULL,
    status                  text        NOT NULL,
    source                  text        NOT NULL,
    product_id              text        NOT NULL DEFAULT '',
    provider_reference      text        NOT NULL DEFAULT '',
    active_until            timestamptz,
    grace_until             timestamptz,
    provider_status         text        NOT NULL DEFAULT '',
    environment             text        NOT NULL DEFAULT 'production',
    original_transaction_id text        NOT NULL DEFAULT '',
    base_plan_id            text        NOT NULL DEFAULT '',
    auto_renewing           boolean     NOT NULL DEFAULT false,
    last_event_at           timestamptz NOT NULL,
    store_purchase_id       uuid,
    created_at              timestamptz NOT NULL DEFAULT now(),
    updated_at              timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, email, entitlement_type, source),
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
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    ),
    CONSTRAINT app_entitlements_source_valid CHECK (
        source IN ('legacy', 'manual', 'google_play', 'app_store')
    ),
    CONSTRAINT app_entitlements_product_length CHECK (char_length(product_id) <= 200),
    CONSTRAINT app_entitlements_reference_length CHECK (
        char_length(provider_reference) <= 255
    ),
    CONSTRAINT app_entitlements_provider_status_length CHECK (
        char_length(provider_status) <= 80
    ),
    CONSTRAINT app_entitlements_original_transaction_length CHECK (
        char_length(original_transaction_id) <= 255
    ),
    CONSTRAINT app_entitlements_base_plan_length CHECK (char_length(base_plan_id) <= 80),
    CONSTRAINT app_entitlements_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_entitlements_subscription_deadline CHECK (
        entitlement_type NOT IN ('monthly', 'annual')
        OR active_until IS NOT NULL
        OR status IN (
            'pending', 'on_hold', 'paused', 'expired',
            'refunded', 'revoked', 'failed'
        )
    ),
    CONSTRAINT app_entitlements_grace_order CHECK (
        grace_until IS NULL
        OR active_until IS NULL
        OR grace_until >= active_until
    ),
    CONSTRAINT app_entitlements_legacy_lifetime CHECK (
        source <> 'legacy' OR entitlement_type = 'lifetime'
    )
);

CREATE INDEX IF NOT EXISTS app_entitlements_status_idx
    ON app_entitlements (status, active_until, grace_until);

CREATE INDEX IF NOT EXISTS app_entitlements_scope_idx
    ON app_entitlements (appid, email, source);

CREATE INDEX IF NOT EXISTS app_entitlements_store_purchase_idx
    ON app_entitlements (store_purchase_id)
    WHERE store_purchase_id IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Perfiles publicos de aplicacion y cuentas de servicio Firebase
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_profiles (
    appid                     text        PRIMARY KEY,
    name                      text        NOT NULL,
    icon_url                  text,
    support_url               text,
    app_store_id              text,
    android_app_id            text,
    firebase_service_accounts jsonb       DEFAULT NULL,
    created_at                timestamptz NOT NULL DEFAULT now(),
    updated_at                timestamptz NOT NULL DEFAULT now(),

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
    ),
    CONSTRAINT app_profiles_app_store_id_valid CHECK (
        app_store_id IS NULL OR (
            app_store_id = btrim(app_store_id)
            AND app_store_id ~ '^[0-9]{1,20}$'
        )
    ),
    CONSTRAINT app_profiles_android_app_id_valid CHECK (
        android_app_id IS NULL OR (
            android_app_id = lower(btrim(android_app_id))
            AND android_app_id ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
        )
    )
);

INSERT INTO app_profiles (
    appid,
    name,
    icon_url,
    app_store_id,
    android_app_id
)
VALUES (
    'com.vozgymxl.fitness.app',
    'VozGymXL',
    'https://vozgymxl.com/assets/favicon.png',
    '6816765214',
    'com.vozgymxl.fitness.app'
)
ON CONFLICT (appid) DO NOTHING;

-- ---------------------------------------------------------------------------
-- Temas FCM por aplicacion, idioma y plataforma
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_push_topics (
    appid       text        NOT NULL REFERENCES app_profiles (appid) ON DELETE CASCADE,
    language    text        NOT NULL,
    platform    text        NOT NULL,
    topic_code  text        NOT NULL,
    created_at  timestamptz NOT NULL DEFAULT now(),
    updated_at  timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (appid, language, platform),
    CONSTRAINT app_push_topics_topic_key UNIQUE (appid, topic_code),
    CONSTRAINT app_push_topics_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_push_topics_language_valid CHECK (
        language = lower(btrim(language))
        AND language ~ '^[a-z]{2}$'
    ),
    CONSTRAINT app_push_topics_platform_valid CHECK (
        platform IN ('all', 'android', 'ios')
    ),
    CONSTRAINT app_push_topics_code_valid CHECK (
        topic_code = lower(btrim(topic_code))
        AND topic_code ~ '^[a-z0-9][a-z0-9._-]{1,199}$'
    )
);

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

-- ---------------------------------------------------------------------------
-- Atencion al cliente
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_support_ticket_categories (
    code       text        NOT NULL,
    language   char(2)     NOT NULL,
    name       text        NOT NULL,
    sort_order integer     NOT NULL DEFAULT 10,
    active     boolean     NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),

    PRIMARY KEY (code, language),
    CONSTRAINT app_support_ticket_categories_code_valid CHECK (
        code = lower(btrim(code))
        AND code ~ '^[a-z][a-z0-9_]{1,49}$'
    ),
    CONSTRAINT app_support_ticket_categories_language_valid CHECK (
        language IN (
            'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
            'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
        )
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

INSERT INTO app_support_ticket_categories (code, language, name, sort_order)
VALUES
    ('consultation_suggestion', 'es', 'Consulta - Sugerencia', 10),
    ('complaint_failure_report', 'es', 'Reclamo - Reportar Falla', 20),
    ('billing_subscription', 'es', 'Pago y compras en la APP', 30),
    ('consultation_suggestion', 'en', 'Consultation - Suggestion', 10),
    ('complaint_failure_report', 'en', 'Complaint - Report Failure', 20),
    ('billing_subscription', 'en', 'Payment and purchases in the APP', 30),
    ('consultation_suggestion', 'pt', 'Consulta - Sugestão', 10),
    ('complaint_failure_report', 'pt', 'Reclamação - Reportar Falha', 20),
    ('billing_subscription', 'pt', 'Pagamento e compras no APP', 30),
    ('consultation_suggestion', 'it', 'Consultazione - Suggerimento', 10),
    ('complaint_failure_report', 'it', 'Reclamo - Segnalare un guasto', 20),
    ('billing_subscription', 'it', 'Pagamenti e acquisti nell''APP', 30),
    ('consultation_suggestion', 'fr', 'Consultation - Suggestion', 10),
    ('complaint_failure_report', 'fr', 'Réclamation - Signaler une panne', 20),
    ('billing_subscription', 'fr', 'Paiement et achats dans l’APP', 30),
    ('consultation_suggestion', 'de', 'Anfrage - Vorschlag', 10),
    ('complaint_failure_report', 'de', 'Beschwerde - Fehler melden', 20),
    ('billing_subscription', 'de', 'Zahlung und Käufe in der APP', 30),
    ('consultation_suggestion', 'ru', 'Консультация - Пожелание', 10),
    ('complaint_failure_report', 'ru', 'Жалоба - Сообщить о сбое', 20),
    ('billing_subscription', 'ru', 'Оплата и покупки в приложении', 30),
    ('consultation_suggestion', 'uk', 'Консультація - Пропозиція', 10),
    ('complaint_failure_report', 'uk', 'Скарга - Повідомити про збій', 20),
    ('billing_subscription', 'uk', 'Оплата та покупки в застосунку', 30),
    ('consultation_suggestion', 'pl', 'Konsultacja - Sugestia', 10),
    ('complaint_failure_report', 'pl', 'Reklamacja - Zgłoś błąd', 20),
    ('billing_subscription', 'pl', 'Płatności i zakupy w aplikacji', 30),
    ('consultation_suggestion', 'nl', 'Vraag - Suggestie', 10),
    ('complaint_failure_report', 'nl', 'Klacht - Storing melden', 20),
    ('billing_subscription', 'nl', 'Betaling en aankopen in de APP', 30),
    ('consultation_suggestion', 'tr', 'Danışma - Öneri', 10),
    ('complaint_failure_report', 'tr', 'Şikâyet - Arıza bildir', 20),
    ('billing_subscription', 'tr', 'Uygulamada ödeme ve satın almalar', 30),
    ('consultation_suggestion', 'id', 'Konsultasi - Saran', 10),
    ('complaint_failure_report', 'id', 'Keluhan - Laporkan gangguan', 20),
    ('billing_subscription', 'id', 'Pembayaran dan pembelian di aplikasi', 30),
    ('consultation_suggestion', 'vi', 'Tư vấn - Góp ý', 10),
    ('complaint_failure_report', 'vi', 'Khiếu nại - Báo lỗi', 20),
    ('billing_subscription', 'vi', 'Thanh toán và mua hàng trong ứng dụng', 30),
    ('consultation_suggestion', 'ar', 'استشارة - اقتراح', 10),
    ('complaint_failure_report', 'ar', 'شكوى - الإبلاغ عن عطل', 20),
    ('billing_subscription', 'ar', 'الدفع والمشتريات في التطبيق', 30),
    ('consultation_suggestion', 'bn', 'পরামর্শ - প্রস্তাব', 10),
    ('complaint_failure_report', 'bn', 'অভিযোগ - ত্রুটি জানান', 20),
    ('billing_subscription', 'bn', 'অ্যাপে পেমেন্ট ও কেনাকাটা', 30),
    ('consultation_suggestion', 'hi', 'परामर्श - सुझाव', 10),
    ('complaint_failure_report', 'hi', 'शिकायत - खराबी की सूचना दें', 20),
    ('billing_subscription', 'hi', 'ऐप में भुगतान और खरीदारी', 30),
    ('consultation_suggestion', 'ja', 'ご意見・ご提案', 10),
    ('complaint_failure_report', 'ja', '不具合の報告', 20),
    ('billing_subscription', 'ja', 'アプリ内の支払いと購入', 30),
    ('consultation_suggestion', 'ko', '문의 - 제안', 10),
    ('complaint_failure_report', 'ko', '불편 신고 - 오류 보고', 20),
    ('billing_subscription', 'ko', '앱 내 결제 및 구매', 30),
    ('consultation_suggestion', 'ur', 'مشورہ - تجویز', 10),
    ('complaint_failure_report', 'ur', 'شکایت - خرابی کی اطلاع', 20),
    ('billing_subscription', 'ur', 'ایپ میں ادائیگی اور خریداری', 30),
    ('consultation_suggestion', 'zh', '咨询 - 建议', 10),
    ('complaint_failure_report', 'zh', '投诉 - 报告故障', 20),
    ('billing_subscription', 'zh', '应用内付款与购买', 30)
ON CONFLICT (code, language) DO NOTHING;

CREATE TABLE IF NOT EXISTS app_support_tickets (
    id              uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    ticket_code     text        NOT NULL,
    appid           text        NOT NULL REFERENCES app_profiles (appid) ON DELETE RESTRICT,
    category_code   text        NOT NULL,
    email           text        NOT NULL,
    language        char(2)     NOT NULL,
    request_text    text        NOT NULL,
    requested_at    timestamptz NOT NULL DEFAULT now(),
    status          text        NOT NULL DEFAULT 'open',
    resolution      text,
    resolution_text text,
    closed_at       timestamptz,
    updated_at      timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_support_tickets_ticket_code_key UNIQUE (ticket_code),
    CONSTRAINT app_support_tickets_category_language_fkey
        FOREIGN KEY (category_code, language)
        REFERENCES app_support_ticket_categories (code, language)
        ON DELETE RESTRICT,
    CONSTRAINT app_support_tickets_ticket_code_valid CHECK (
        ticket_code ~ '^ATN-[A-Z0-9]{5}-[A-Z0-9]{5}$'
    ),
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

CREATE UNIQUE INDEX IF NOT EXISTS app_support_tickets_open_email_key
    ON app_support_tickets (appid, lower(email))
    WHERE status IN ('open', 'in_review');

CREATE INDEX IF NOT EXISTS app_support_tickets_appid_time_idx
    ON app_support_tickets (appid, requested_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS app_support_tickets_appid_code_idx
    ON app_support_tickets (appid, ticket_code);

CREATE INDEX IF NOT EXISTS app_support_tickets_email_time_idx
    ON app_support_tickets (lower(email), requested_at DESC, id DESC);

-- ---------------------------------------------------------------------------
-- Catalogo comercial comprable por aplicacion y tienda
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_store_plans (
    id           bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid        text        NOT NULL,
    store        text        NOT NULL,
    plan_code    text        NOT NULL,
    product_id   text        NOT NULL,
    base_plan_id text        NOT NULL DEFAULT '',
    sort_order   integer     NOT NULL DEFAULT 10,
    active       boolean     NOT NULL DEFAULT true,
    created_at   timestamptz NOT NULL DEFAULT now(),
    updated_at   timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_store_plans_identity_key UNIQUE (
        appid, store, plan_code
    ),
    CONSTRAINT app_store_plans_product_key UNIQUE (
        appid, store, product_id, base_plan_id
    ),
    CONSTRAINT app_store_plans_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_store_plans_store_valid CHECK (
        store IN ('google_play', 'app_store')
    ),
    CONSTRAINT app_store_plans_code_valid CHECK (
        plan_code IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_store_plans_product_length CHECK (
        char_length(product_id) BETWEEN 1 AND 200
    ),
    CONSTRAINT app_store_plans_base_plan_length CHECK (
        char_length(base_plan_id) <= 80
    ),
    CONSTRAINT app_store_plans_offer_shape CHECK (
        (
            store = 'google_play'
            AND plan_code IN ('monthly', 'annual')
            AND char_length(base_plan_id) BETWEEN 1 AND 80
        )
        OR (
            (store = 'app_store' OR plan_code = 'lifetime')
            AND base_plan_id = ''
        )
    ),
    CONSTRAINT app_store_plans_sort_order_valid CHECK (
        sort_order BETWEEN 0 AND 10000
    )
);

CREATE INDEX IF NOT EXISTS app_store_plans_catalog_idx
    ON app_store_plans (appid, store, active, sort_order, plan_code);

INSERT INTO app_store_plans (
    appid, store, plan_code, product_id, base_plan_id, sort_order
)
VALUES
    ('com.vozgymxl.fitness.app', 'google_play', 'monthly', 'vozgymxl_premium', 'monthly', 10),
    ('com.vozgymxl.fitness.app', 'google_play', 'annual', 'vozgymxl_premium', 'annual', 20),
    ('com.vozgymxl.fitness.app', 'google_play', 'lifetime', 'vozgymxl_lifetime', '', 30),
    ('com.vozgymxl.fitness.app', 'app_store', 'monthly', 'vozgymxl_monthly', '', 10),
    ('com.vozgymxl.fitness.app', 'app_store', 'annual', 'vozgymxl_annual', '', 20),
    ('com.vozgymxl.fitness.app', 'app_store', 'lifetime', 'vozgymxl_lifetime', '', 30)
ON CONFLICT (appid, store, plan_code) DO NOTHING;

-- ---------------------------------------------------------------------------
-- Historial idempotente de eventos de pago
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_payment_events (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid                   text        NOT NULL,
    email                   text        NOT NULL,
    store_purchase_id       uuid,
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
    CONSTRAINT app_payment_events_event_length CHECK (
        char_length(event_id) BETWEEN 1 AND 160
    ),
    CONSTRAINT app_payment_events_provider_valid CHECK (
        provider IN ('legacy', 'manual', 'google_play', 'app_store')
    ),
    CONSTRAINT app_payment_events_transaction_length CHECK (
        char_length(provider_transaction_id) BETWEEN 1 AND 255
    ),
    CONSTRAINT app_payment_events_product_length CHECK (char_length(product_id) <= 200),
    CONSTRAINT app_payment_events_type_valid CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_payment_events_status_valid CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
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
    CONSTRAINT app_payment_events_provider_status_length CHECK (
        char_length(provider_status) <= 80
    ),
    CONSTRAINT app_payment_events_environment_valid CHECK (
        environment IN ('production', 'sandbox')
    ),
    CONSTRAINT app_payment_events_original_transaction_length CHECK (
        char_length(original_transaction_id) <= 255
    ),
    CONSTRAINT app_payment_events_base_plan_length CHECK (
        char_length(base_plan_id) <= 80
    ),
    CONSTRAINT app_payment_events_linked_transaction_length CHECK (
        char_length(linked_transaction_id) <= 255
    )
);

CREATE INDEX IF NOT EXISTS app_payment_events_user_time_idx
    ON app_payment_events (appid, email, occurred_at DESC);

CREATE INDEX IF NOT EXISTS app_payment_events_store_purchase_idx
    ON app_payment_events (store_purchase_id)
    WHERE store_purchase_id IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Actividad y cuota gratuita
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_workout_events (
    id           bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid        text        NOT NULL,
    email        text        NOT NULL,
    plan_id      text        NOT NULL,
    completed_at timestamptz NOT NULL,
    created_at   timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_workout_events_identity_key UNIQUE (
        appid, email, plan_id, completed_at
    ),
    CONSTRAINT app_workout_events_appid_valid CHECK (
        appid = lower(btrim(appid))
        AND appid ~ '^[a-z0-9][a-z0-9._-]{1,99}$'
    ),
    CONSTRAINT app_workout_events_email_normalized CHECK (
        email = lower(btrim(email))
        AND position('@' IN email) > 1
        AND length(email) <= 254
    ),
    CONSTRAINT app_workout_events_plan_length CHECK (
        char_length(plan_id) BETWEEN 1 AND 160
    )
);

CREATE INDEX IF NOT EXISTS app_workout_events_user_time_idx
    ON app_workout_events (appid, email, completed_at DESC);

CREATE INDEX IF NOT EXISTS app_workout_events_account_idx
    ON app_workout_events (appid, email);

-- ---------------------------------------------------------------------------
-- Cuentas comerciales y compras canonicas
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

CREATE TABLE IF NOT EXISTS app_store_purchases (
    id                      uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
    billing_account_id      uuid        REFERENCES app_billing_accounts (id) ON DELETE SET NULL,
    appid                   text        NOT NULL,
    provider                text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment             text        NOT NULL CHECK (environment IN ('production', 'sandbox')),
    entitlement_type        text        NOT NULL CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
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
-- Movimientos visibles de facturacion
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_billing_movements (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid                   text        NOT NULL,
    email                   text        NOT NULL,
    store_purchase_id       uuid,
    payment_event_id        text        NOT NULL,
    action                  text        NOT NULL,
    entitlement_type        text        NOT NULL,
    amount_minor            bigint,
    currency                text,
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
        action IN (
            'purchase', 'renewal', 'cancellation', 'refund', 'grace',
            'revocation', 'restored', 'recovered', 'reactivated',
            'offer_redeemed', 'pending',
            'billing_retry', 'on_hold', 'paused', 'deferred', 'expired',
            'failed', 'refund_declined', 'refund_reversed',
            'price_change_confirmed', 'price_increase', 'renewal_extended',
            'renewal_extension'
        )
    ),
    CONSTRAINT app_billing_movements_type_valid CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    CONSTRAINT app_billing_movements_amount_valid CHECK (amount_minor >= 0),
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

CREATE INDEX IF NOT EXISTS app_billing_movements_store_purchase_idx
    ON app_billing_movements (store_purchase_id, purchased_at DESC, id DESC)
    WHERE store_purchase_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS app_billing_movements_store_key
    ON app_billing_movements (
        store_purchase_id, provider, environment,
        provider_transaction_id, action
    )
    WHERE store_purchase_id IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Notificaciones de tienda que aun no tienen una cuenta vinculada
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS app_unclaimed_store_events (
    id                      bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    provider                text        NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment             text        NOT NULL CHECK (environment IN ('production', 'sandbox')),
    event_id                text        NOT NULL,
    transaction_key         text        NOT NULL,
    provider_transaction_id text        NOT NULL,
    product_id              text        NOT NULL DEFAULT '',
    base_plan_id            text        NOT NULL DEFAULT '',
    entitlement_type        text        NOT NULL CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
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

    CONSTRAINT app_unclaimed_store_events_provider_event_key UNIQUE (
        provider, event_id
    )
);

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_transaction_idx
    ON app_unclaimed_store_events (
        provider, environment, transaction_key, occurred_at
    );

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_claimed_idx
    ON app_unclaimed_store_events (claimed_at);

-- ---------------------------------------------------------------------------
-- Seguridad, enrolamiento, dispositivos y sesiones
-- ---------------------------------------------------------------------------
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
    CONSTRAINT app_enrollment_tickets_version_length CHECK (
        char_length(app_version) <= 50
    )
);

CREATE INDEX IF NOT EXISTS app_enrollment_tickets_user_idx
    ON app_enrollment_tickets (user_id, consumed_at, expires_at);

CREATE TABLE IF NOT EXISTS app_devices (
    id                 text        PRIMARY KEY,
    user_id            uuid        NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    appid              text        NOT NULL,
    email              text        NOT NULL,
    installation_id    text        NOT NULL,
    platform           text        NOT NULL,
    app_version        text        NOT NULL DEFAULT '',
    device_name        text,
    manufacturer       text,
    brand              text,
    model              text,
    hardware           text,
    system_name        text,
    system_version     text,
    is_physical_device boolean,
    created_at         timestamptz NOT NULL DEFAULT now(),
    last_seen_at       timestamptz NOT NULL DEFAULT now(),
    revoked_at         timestamptz,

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
    CONSTRAINT app_devices_version_length CHECK (char_length(app_version) <= 50),
    CONSTRAINT app_devices_device_name_length CHECK (
        device_name IS NULL OR char_length(device_name) <= 120
    ),
    CONSTRAINT app_devices_manufacturer_length CHECK (
        manufacturer IS NULL OR char_length(manufacturer) <= 80
    ),
    CONSTRAINT app_devices_brand_length CHECK (
        brand IS NULL OR char_length(brand) <= 80
    ),
    CONSTRAINT app_devices_model_length CHECK (
        model IS NULL OR char_length(model) <= 120
    ),
    CONSTRAINT app_devices_hardware_length CHECK (
        hardware IS NULL OR char_length(hardware) <= 120
    ),
    CONSTRAINT app_devices_system_name_length CHECK (
        system_name IS NULL OR char_length(system_name) <= 40
    ),
    CONSTRAINT app_devices_system_version_length CHECK (
        system_version IS NULL OR char_length(system_version) <= 80
    )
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
