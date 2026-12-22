-- Esquema completo de VozGymXL para SQLite local.
--
-- Construye la base desde cero:
--
--     sqlite3 db/vozgymxl.db < db/script_sqllite.sql
--
-- Los datos locales de prueba se cargan despues con script_sqllite_carga.sql.

PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;

CREATE TABLE IF NOT EXISTS app_users (
    id                 TEXT PRIMARY KEY,
    appid              TEXT NOT NULL,
    applanguage        TEXT NOT NULL DEFAULT 'en',
    appversion         TEXT CHECK (
        appversion IS NULL OR length(appversion) BETWEEN 1 AND 50
    ),
    id_avatar          INTEGER,
    avatar_image       BLOB,
    email              TEXT NOT NULL,
    name               TEXT NOT NULL,
    sex                TEXT NOT NULL,
    age                INTEGER NOT NULL,
    experience         TEXT NOT NULL,
    device_country     TEXT,
    device_os          TEXT NOT NULL,
    device_os_version  TEXT,
    provider_id        TEXT CHECK (
        provider_id IS NULL OR provider_id IN ('google_play', 'app_store')
    ),
    fullaccess         INTEGER CHECK (
        fullaccess IS NULL OR fullaccess IN (0, 1)
    ),
    fullaccess_expired TEXT,
    push_provider      TEXT CHECK (
        push_provider IS NULL OR push_provider IN ('fcm')
    ),
    push_token_type    TEXT CHECK (
        push_token_type IS NULL OR push_token_type IN ('fid', 'fcm')
    ),
    push_token         TEXT CHECK (
        push_token IS NULL OR length(push_token) <= 4096
    ),
    push_enabled       INTEGER CHECK (
        push_enabled IS NULL OR push_enabled IN (0, 1)
    ),
    terms_accepted     INTEGER NOT NULL DEFAULT 0,
    terms_accepted_at  TEXT,
    email_verified     INTEGER NOT NULL DEFAULT 0,
    email_verified_at  TEXT,
    last_registered_at TEXT NOT NULL,
    origin_ip          TEXT,
    user_agent         TEXT,
    created_at         TEXT NOT NULL,
    updated_at         TEXT NOT NULL,
    deleted_at         TEXT
);

CREATE INDEX IF NOT EXISTS app_users_email_idx ON app_users (email);
CREATE UNIQUE INDEX IF NOT EXISTS app_users_app_email_provider_active_key
    ON app_users (appid, email, COALESCE(provider_id, ''))
    WHERE deleted_at IS NULL;

CREATE TABLE IF NOT EXISTS app_billing_accounts (
    id            TEXT PRIMARY KEY,
    appid         TEXT NOT NULL,
    provider      TEXT NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    primary_email TEXT,
    created_at    TEXT NOT NULL,
    updated_at    TEXT NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS app_billing_accounts_primary_email_key
    ON app_billing_accounts (appid, provider, primary_email)
    WHERE primary_email IS NOT NULL;

CREATE TABLE IF NOT EXISTS app_billing_account_users (
    billing_account_id TEXT NOT NULL REFERENCES app_billing_accounts (id) ON DELETE CASCADE,
    appid              TEXT NOT NULL,
    email              TEXT NOT NULL,
    provider           TEXT NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    created_at         TEXT NOT NULL,
    revoked_at         TEXT,
    PRIMARY KEY (billing_account_id, appid, email, provider)
);

CREATE UNIQUE INDEX IF NOT EXISTS app_billing_account_users_active_key
    ON app_billing_account_users (appid, email, provider)
    WHERE revoked_at IS NULL;

CREATE TABLE IF NOT EXISTS app_store_purchases (
    id                      TEXT PRIMARY KEY,
    billing_account_id      TEXT REFERENCES app_billing_accounts (id) ON DELETE SET NULL,
    appid                   TEXT NOT NULL,
    provider                TEXT NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment             TEXT NOT NULL CHECK (environment IN ('production', 'sandbox')),
    entitlement_type        TEXT NOT NULL CHECK (entitlement_type IN ('monthly', 'annual', 'lifetime')),
    status                  TEXT NOT NULL CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    ),
    product_id              TEXT NOT NULL DEFAULT '',
    provider_reference      TEXT NOT NULL DEFAULT '',
    original_transaction_id TEXT NOT NULL DEFAULT '',
    active_until            TEXT,
    grace_until             TEXT,
    provider_status         TEXT NOT NULL DEFAULT '',
    base_plan_id            TEXT NOT NULL DEFAULT '',
    auto_renewing           INTEGER NOT NULL DEFAULT 0 CHECK (auto_renewing IN (0, 1)),
    last_event_at           TEXT NOT NULL,
    created_at              TEXT NOT NULL,
    updated_at              TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS app_store_purchases_account_idx
    ON app_store_purchases (billing_account_id, appid, provider);

CREATE TABLE IF NOT EXISTS app_store_purchase_identifiers (
    appid             TEXT NOT NULL,
    provider          TEXT NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    environment       TEXT NOT NULL CHECK (environment IN ('production', 'sandbox')),
    identifier_kind   TEXT NOT NULL CHECK (
        identifier_kind IN (
            'apple_original_transaction_id', 'google_purchase_token'
        )
    ),
    identifier_value  TEXT NOT NULL,
    store_purchase_id TEXT NOT NULL REFERENCES app_store_purchases (id) ON DELETE CASCADE,
    created_at        TEXT NOT NULL,
    PRIMARY KEY (
        appid, provider, environment, identifier_kind, identifier_value
    )
);

CREATE INDEX IF NOT EXISTS app_store_purchase_identifiers_purchase_idx
    ON app_store_purchase_identifiers (store_purchase_id);

CREATE TABLE IF NOT EXISTS app_training_backups (
    user_id    TEXT PRIMARY KEY REFERENCES app_users (id) ON DELETE CASCADE,
    -- Un único GZIP con {"plans":...,"progress":...}.
    payload_gzip BLOB NOT NULL,
    gzip_size_kb INTEGER NOT NULL DEFAULT 0 CHECK (gzip_size_kb >= 0),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS verification_codes (
    id             INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id        TEXT NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    code_hash      TEXT NOT NULL,
    sent_at        TEXT NOT NULL,
    expires_at     TEXT NOT NULL,
    attempts       INTEGER NOT NULL DEFAULT 0,
    max_attempts   INTEGER NOT NULL DEFAULT 5,
    consumed_at    TEXT,
    invalidated_at TEXT
);

CREATE INDEX IF NOT EXISTS verification_codes_user_idx ON verification_codes (user_id, consumed_at, invalidated_at);

CREATE TABLE IF NOT EXISTS app_entitlements (
    appid              TEXT NOT NULL,
    email              TEXT NOT NULL,
    entitlement_type   TEXT NOT NULL,
    status             TEXT NOT NULL,
    source             TEXT NOT NULL,
    product_id         TEXT NOT NULL DEFAULT '',
    provider_reference TEXT NOT NULL DEFAULT '',
    active_until       TEXT,
    grace_until        TEXT,
    provider_status    TEXT NOT NULL DEFAULT '',
    environment        TEXT NOT NULL DEFAULT 'production',
    original_transaction_id TEXT NOT NULL DEFAULT '',
    base_plan_id       TEXT NOT NULL DEFAULT '',
    auto_renewing      INTEGER NOT NULL DEFAULT 0,
    last_event_at      TEXT NOT NULL,
    store_purchase_id  TEXT,
    created_at         TEXT NOT NULL,
    updated_at         TEXT NOT NULL,
    PRIMARY KEY (appid, email, entitlement_type, source)
);

CREATE INDEX IF NOT EXISTS app_entitlements_status_idx
    ON app_entitlements (status, active_until, grace_until);

CREATE INDEX IF NOT EXISTS app_entitlements_scope_idx
    ON app_entitlements (appid, email, source);

CREATE INDEX IF NOT EXISTS app_entitlements_store_purchase_idx
    ON app_entitlements (store_purchase_id)
    WHERE store_purchase_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS app_profiles (
    appid                     TEXT PRIMARY KEY CHECK (
        appid = lower(trim(appid))
        AND length(appid) BETWEEN 2 AND 100
    ),
    name                      TEXT NOT NULL CHECK (
        name = trim(name)
        AND length(name) BETWEEN 1 AND 120
        AND instr(name, char(9)) = 0
        AND instr(name, char(10)) = 0
        AND instr(name, char(13)) = 0
    ),
    icon_url                  TEXT CHECK (
        icon_url IS NULL OR (
            icon_url = trim(icon_url)
            AND length(icon_url) BETWEEN 9 AND 2048
            AND substr(icon_url, 1, 8) = 'https://'
            AND instr(icon_url, ' ') = 0
            AND instr(icon_url, char(9)) = 0
            AND instr(icon_url, char(10)) = 0
            AND instr(icon_url, char(13)) = 0
        )
    ),
    support_url               TEXT CHECK (
        support_url IS NULL OR (
            support_url = trim(support_url)
            AND length(support_url) BETWEEN 9 AND 2048
            AND substr(support_url, 1, 8) = 'https://'
            AND instr(support_url, ' ') = 0
            AND instr(support_url, char(9)) = 0
            AND instr(support_url, char(10)) = 0
            AND instr(support_url, char(13)) = 0
        )
    ),
    app_store_id              TEXT CHECK (
        app_store_id IS NULL OR (
            app_store_id = trim(app_store_id)
            AND length(app_store_id) BETWEEN 1 AND 20
            AND app_store_id NOT GLOB '*[^0-9]*'
        )
    ),
    android_app_id            TEXT CHECK (
        android_app_id IS NULL OR (
            android_app_id = lower(trim(android_app_id))
            AND length(android_app_id) BETWEEN 2 AND 100
            AND android_app_id NOT GLOB '*[^a-z0-9._-]*'
            AND substr(android_app_id, 1, 1) GLOB '[a-z0-9]'
        )
    ),
    firebase_service_accounts TEXT DEFAULT NULL CHECK (
        firebase_service_accounts IS NULL
        OR json_valid(firebase_service_accounts)
    ),
    created_at                TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    updated_at                TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now'))
);

INSERT OR IGNORE INTO app_profiles (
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
);

UPDATE app_profiles
   SET icon_url = 'https://vozgymxl.com/assets/favicon.png',
       updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now')
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND icon_url = 'https://vozgymxl.com/assets/icon-512.png';

CREATE TABLE IF NOT EXISTS app_push_topics (
    appid       TEXT NOT NULL REFERENCES app_profiles (appid) ON DELETE CASCADE,
    language    TEXT NOT NULL CHECK (
        language = lower(trim(language))
        AND length(language) = 2
        AND substr(language, 1, 1) GLOB '[a-z]'
        AND substr(language, 2, 1) GLOB '[a-z]'
    ),
    platform    TEXT NOT NULL CHECK (platform IN ('all', 'android', 'ios')),
    topic_code  TEXT NOT NULL CHECK (
        topic_code = lower(trim(topic_code))
        AND length(topic_code) BETWEEN 2 AND 200
        AND topic_code NOT GLOB '*[^a-z0-9._-]*'
        AND substr(topic_code, 1, 1) GLOB '[a-z0-9]'
    ),
    created_at  TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    updated_at  TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),

    PRIMARY KEY (appid, language, platform),
    UNIQUE (appid, topic_code)
);

INSERT OR IGNORE INTO app_push_topics (appid, language, platform, topic_code)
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
    ('com.vozgymxl.fitness.app', 'zh', 'ios', 'vozgymxl_global_zh_ios');

-- Casos de contactabilidad mantenibles como datos: los nuevos motivos se
-- agregan con INSERT sin modificar el esquema de tickets.
CREATE TABLE IF NOT EXISTS app_support_ticket_categories (
    code       TEXT NOT NULL CHECK (
        code = lower(trim(code))
        AND length(code) BETWEEN 2 AND 50
        AND substr(code, 1, 1) GLOB '[a-z]'
        AND code NOT GLOB '*[^a-z0-9_]*'
    ),
    language   TEXT NOT NULL CHECK (
        length(language) = 2
        AND language IN (
            'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
            'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
        )
    ),
    name       TEXT NOT NULL CHECK (
        name = trim(name)
        AND length(name) BETWEEN 1 AND 120
        AND instr(name, char(9)) = 0
        AND instr(name, char(10)) = 0
        AND instr(name, char(13)) = 0
    ),
    sort_order INTEGER NOT NULL DEFAULT 10 CHECK (
        sort_order BETWEEN 0 AND 10000
    ),
    active     INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
    created_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    updated_at TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')),
    PRIMARY KEY (code, language)
);

INSERT OR IGNORE INTO app_support_ticket_categories (
    code, language, name, sort_order, active
)
VALUES
    ('consultation_suggestion', 'es', 'Consulta - Sugerencia', 10, 1),
    ('complaint_failure_report', 'es', 'Reclamo - Reportar Falla', 20, 1),
    ('billing_subscription', 'es', 'Pago y compras en la APP', 30, 1),
    ('consultation_suggestion', 'en', 'Consultation - Suggestion', 10, 1),
    ('complaint_failure_report', 'en', 'Complaint - Report Failure', 20, 1),
    ('billing_subscription', 'en', 'Payment and purchases in the APP', 30, 1),
    ('consultation_suggestion', 'pt', 'Consulta - Sugestão', 10, 1),
    ('complaint_failure_report', 'pt', 'Reclamação - Reportar Falha', 20, 1),
    ('billing_subscription', 'pt', 'Pagamento e compras no APP', 30, 1),
    ('consultation_suggestion', 'it', 'Consultazione - Suggerimento', 10, 1),
    ('complaint_failure_report', 'it', 'Reclamo - Segnalare un guasto', 20, 1),
    ('billing_subscription', 'it', 'Pagamenti e acquisti nell''APP', 30, 1),
    ('consultation_suggestion', 'fr', 'Consultation - Suggestion', 10, 1),
    ('complaint_failure_report', 'fr', 'Réclamation - Signaler une panne', 20, 1),
    ('billing_subscription', 'fr', 'Paiement et achats dans l’APP', 30, 1),
    ('consultation_suggestion', 'de', 'Anfrage - Vorschlag', 10, 1),
    ('complaint_failure_report', 'de', 'Beschwerde - Fehler melden', 20, 1),
    ('billing_subscription', 'de', 'Zahlung und Käufe in der APP', 30, 1),
    ('consultation_suggestion', 'ru', 'Консультация - Пожелание', 10, 1),
    ('complaint_failure_report', 'ru', 'Жалоба - Сообщить о сбое', 20, 1),
    ('billing_subscription', 'ru', 'Оплата и покупки в приложении', 30, 1),
    ('consultation_suggestion', 'uk', 'Консультація - Пропозиція', 10, 1),
    ('complaint_failure_report', 'uk', 'Скарга - Повідомити про збій', 20, 1),
    ('billing_subscription', 'uk', 'Оплата та покупки в застосунку', 30, 1),
    ('consultation_suggestion', 'pl', 'Konsultacja - Sugestia', 10, 1),
    ('complaint_failure_report', 'pl', 'Reklamacja - Zgłoś błąd', 20, 1),
    ('billing_subscription', 'pl', 'Płatności i zakupy w aplikacji', 30, 1),
    ('consultation_suggestion', 'nl', 'Vraag - Suggestie', 10, 1),
    ('complaint_failure_report', 'nl', 'Klacht - Storing melden', 20, 1),
    ('billing_subscription', 'nl', 'Betaling en aankopen in de APP', 30, 1),
    ('consultation_suggestion', 'tr', 'Danışma - Öneri', 10, 1),
    ('complaint_failure_report', 'tr', 'Şikâyet - Arıza bildir', 20, 1),
    ('billing_subscription', 'tr', 'Uygulamada ödeme ve satın almalar', 30, 1),
    ('consultation_suggestion', 'id', 'Konsultasi - Saran', 10, 1),
    ('complaint_failure_report', 'id', 'Keluhan - Laporkan gangguan', 20, 1),
    ('billing_subscription', 'id', 'Pembayaran dan pembelian di aplikasi', 30, 1),
    ('consultation_suggestion', 'vi', 'Tư vấn - Góp ý', 10, 1),
    ('complaint_failure_report', 'vi', 'Khiếu nại - Báo lỗi', 20, 1),
    ('billing_subscription', 'vi', 'Thanh toán và mua hàng trong ứng dụng', 30, 1),
    ('consultation_suggestion', 'ar', 'استشارة - اقتراح', 10, 1),
    ('complaint_failure_report', 'ar', 'شكوى - الإبلاغ عن عطل', 20, 1),
    ('billing_subscription', 'ar', 'الدفع والمشتريات في التطبيق', 30, 1),
    ('consultation_suggestion', 'bn', 'পরামর্শ - প্রস্তাব', 10, 1),
    ('complaint_failure_report', 'bn', 'অভিযোগ - ত্রুটি জানান', 20, 1),
    ('billing_subscription', 'bn', 'অ্যাপে পেমেন্ট ও কেনাকাটা', 30, 1),
    ('consultation_suggestion', 'hi', 'परामर्श - सुझाव', 10, 1),
    ('complaint_failure_report', 'hi', 'शिकायत - खराबी की सूचना दें', 20, 1),
    ('billing_subscription', 'hi', 'ऐप में भुगतान और खरीदारी', 30, 1),
    ('consultation_suggestion', 'ja', 'ご意見・ご提案', 10, 1),
    ('complaint_failure_report', 'ja', '不具合の報告', 20, 1),
    ('billing_subscription', 'ja', 'アプリ内の支払いと購入', 30, 1),
    ('consultation_suggestion', 'ko', '문의 - 제안', 10, 1),
    ('complaint_failure_report', 'ko', '불편 신고 - 오류 보고', 20, 1),
    ('billing_subscription', 'ko', '앱 내 결제 및 구매', 30, 1),
    ('consultation_suggestion', 'ur', 'مشورہ - تجویز', 10, 1),
    ('complaint_failure_report', 'ur', 'شکایت - خرابی کی اطلاع', 20, 1),
    ('billing_subscription', 'ur', 'ایپ میں ادائیگی اور خریداری', 30, 1),
    ('consultation_suggestion', 'zh', '咨询 - 建议', 10, 1),
    ('complaint_failure_report', 'zh', '投诉 - 报告故障', 20, 1),
    ('billing_subscription', 'zh', '应用内付款与购买', 30, 1);

CREATE TABLE IF NOT EXISTS app_support_tickets (
    id              TEXT PRIMARY KEY DEFAULT (
        lower(hex(randomblob(4))) || '-' ||
        lower(hex(randomblob(2))) || '-4' ||
        substr(lower(hex(randomblob(2))), 2) || '-' ||
        substr('89ab', 1 + (abs(random()) % 4), 1) ||
        substr(lower(hex(randomblob(2))), 2) || '-' ||
        lower(hex(randomblob(6)))
    ) CHECK (
        id = lower(trim(id))
        AND length(id) = 36
        AND substr(id, 9, 1) = '-'
        AND substr(id, 14, 1) = '-'
        AND substr(id, 15, 1) = '4'
        AND substr(id, 19, 1) = '-'
        AND substr(id, 20, 1) IN ('8', '9', 'a', 'b')
        AND substr(id, 24, 1) = '-'
        AND id NOT GLOB '*[^0-9a-f-]*'
    ),
    ticket_code     TEXT NOT NULL UNIQUE CHECK (
        length(ticket_code) = 15
        AND substr(ticket_code, 1, 4) = 'ATN-'
        AND substr(ticket_code, 10, 1) = '-'
        AND substr(ticket_code, 5, 5) NOT GLOB '*[^A-Z0-9]*'
        AND substr(ticket_code, 11, 5) NOT GLOB '*[^A-Z0-9]*'
    ),
    appid           TEXT NOT NULL REFERENCES app_profiles (appid) ON DELETE RESTRICT CHECK (
        appid = lower(trim(appid))
        AND length(appid) BETWEEN 2 AND 100
        AND substr(appid, 1, 1) GLOB '[a-z0-9]'
        AND appid NOT GLOB '*[^a-z0-9._-]*'
    ),
    category_code   TEXT NOT NULL,
    email           TEXT NOT NULL CHECK (
        email = lower(trim(email))
        AND length(email) <= 254
        AND instr(email, '@') > 1
    ),
    language        TEXT NOT NULL CHECK (
        length(language) = 2
        AND language IN (
            'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja', 'fr', 'de',
            'tr', 'hi', 'ar', 'bn', 'id', 'ur', 'vi', 'nl', 'pl', 'uk'
        )
    ),
    request_text    TEXT NOT NULL CHECK (
        request_text = trim(request_text)
        AND length(request_text) BETWEEN 1 AND 500
    ),
    requested_at    TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')) CHECK (
        julianday(requested_at) IS NOT NULL
    ),
    status          TEXT NOT NULL DEFAULT 'open' CHECK (
        status IN ('open', 'in_review', 'closed')
    ),
    resolution      TEXT CHECK (
        resolution IS NULL OR resolution IN ('accepted', 'rejected')
    ),
    resolution_text TEXT CHECK (
        resolution_text IS NULL OR (
            resolution_text = trim(resolution_text)
            AND length(resolution_text) BETWEEN 1 AND 2000
            AND status = 'closed'
        )
    ),
    closed_at       TEXT CHECK (
        closed_at IS NULL OR (
            julianday(closed_at) IS NOT NULL
            AND julianday(closed_at) >= julianday(requested_at)
        )
    ),
    updated_at      TEXT NOT NULL DEFAULT (strftime('%Y-%m-%dT%H:%M:%fZ', 'now')) CHECK (
        julianday(updated_at) IS NOT NULL
        AND julianday(updated_at) >= julianday(requested_at)
    ),
    CHECK (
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
    CHECK (
        resolution IS NULL
        OR resolution <> 'rejected'
        OR resolution_text IS NOT NULL
    ),
    FOREIGN KEY (category_code, language)
        REFERENCES app_support_ticket_categories (code, language)
        ON DELETE RESTRICT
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

CREATE TABLE IF NOT EXISTS app_store_plans (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    appid        TEXT NOT NULL CHECK (
        appid = lower(trim(appid))
        AND length(appid) BETWEEN 2 AND 100
    ),
    store        TEXT NOT NULL CHECK (store IN ('google_play', 'app_store')),
    plan_code    TEXT NOT NULL CHECK (
        plan_code IN ('monthly', 'annual', 'lifetime')
    ),
    product_id   TEXT NOT NULL CHECK (
        length(product_id) BETWEEN 1 AND 200
    ),
    base_plan_id TEXT NOT NULL DEFAULT '' CHECK (length(base_plan_id) <= 80),
    sort_order   INTEGER NOT NULL DEFAULT 10 CHECK (
        sort_order BETWEEN 0 AND 10000
    ),
    active       INTEGER NOT NULL DEFAULT 1 CHECK (active IN (0, 1)),
    created_at   TEXT NOT NULL,
    updated_at   TEXT NOT NULL,
    UNIQUE (appid, store, plan_code),
    UNIQUE (appid, store, product_id, base_plan_id),
    CHECK (
        (
            store = 'google_play'
            AND plan_code IN ('monthly', 'annual')
            AND length(base_plan_id) BETWEEN 1 AND 80
        )
        OR (
            (store = 'app_store' OR plan_code = 'lifetime')
            AND base_plan_id = ''
        )
    )
);

CREATE INDEX IF NOT EXISTS app_store_plans_catalog_idx
    ON app_store_plans (appid, store, active, sort_order, plan_code);

INSERT OR IGNORE INTO app_store_plans (
    appid, store, plan_code, product_id, base_plan_id, sort_order,
    active, created_at, updated_at
)
VALUES
    ('com.vozgymxl.fitness.app', 'google_play', 'monthly', 'vozgymxl_premium', 'monthly', 10, 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z'),
    ('com.vozgymxl.fitness.app', 'google_play', 'annual', 'vozgymxl_premium', 'annual', 20, 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z'),
    ('com.vozgymxl.fitness.app', 'google_play', 'lifetime', 'vozgymxl_lifetime', '', 30, 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z'),
    ('com.vozgymxl.fitness.app', 'app_store', 'monthly', 'vozgymxl_monthly', '', 10, 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z'),
    ('com.vozgymxl.fitness.app', 'app_store', 'annual', 'vozgymxl_annual', '', 20, 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z'),
    ('com.vozgymxl.fitness.app', 'app_store', 'lifetime', 'vozgymxl_lifetime', '', 30, 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z');

CREATE TABLE IF NOT EXISTS app_payment_events (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    appid                   TEXT NOT NULL,
    email                   TEXT NOT NULL,
    store_purchase_id       TEXT,
    event_id                TEXT NOT NULL,
    provider                TEXT NOT NULL,
    provider_transaction_id TEXT NOT NULL,
    product_id              TEXT NOT NULL DEFAULT '',
    entitlement_type        TEXT NOT NULL,
    status                  TEXT NOT NULL,
    occurred_at             TEXT NOT NULL,
    period_start            TEXT,
    period_end              TEXT,
    grace_until             TEXT,
    provider_status         TEXT NOT NULL DEFAULT '',
    environment             TEXT NOT NULL DEFAULT 'production',
    original_transaction_id TEXT NOT NULL DEFAULT '',
    base_plan_id            TEXT NOT NULL DEFAULT '',
    auto_renewing           INTEGER NOT NULL DEFAULT 0,
    restored                INTEGER NOT NULL DEFAULT 0,
    linked_transaction_id   TEXT NOT NULL DEFAULT '',
    created_at              TEXT NOT NULL,
    UNIQUE (appid, email, event_id)
);

CREATE INDEX IF NOT EXISTS app_payment_events_user_time_idx ON app_payment_events (appid, email, occurred_at DESC);

CREATE INDEX IF NOT EXISTS app_payment_events_store_purchase_idx
    ON app_payment_events (store_purchase_id)
    WHERE store_purchase_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS app_unclaimed_store_events (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    provider                TEXT NOT NULL CHECK (
        provider IN ('google_play', 'app_store')
    ),
    environment             TEXT NOT NULL CHECK (
        environment IN ('production', 'sandbox')
    ),
    event_id                TEXT NOT NULL,
    transaction_key         TEXT NOT NULL,
    provider_transaction_id TEXT NOT NULL,
    product_id              TEXT NOT NULL DEFAULT '',
    base_plan_id            TEXT NOT NULL DEFAULT '',
    entitlement_type        TEXT NOT NULL CHECK (
        entitlement_type IN ('monthly', 'annual', 'lifetime')
    ),
    status                  TEXT NOT NULL CHECK (
        status IN (
            'pending', 'active', 'grace', 'billing_retry', 'on_hold',
            'paused', 'expired', 'cancelled', 'refunded', 'revoked', 'failed'
        )
    ),
    provider_status         TEXT NOT NULL DEFAULT '',
    provider_subtype        TEXT NOT NULL DEFAULT '',
    occurred_at             TEXT NOT NULL,
    period_start            TEXT,
    period_end              TEXT,
    grace_until             TEXT,
    auto_renewing           INTEGER NOT NULL DEFAULT 0 CHECK (
        auto_renewing IN (0, 1)
    ),
    restored                INTEGER NOT NULL DEFAULT 0 CHECK (
        restored IN (0, 1)
    ),
    amount_minor            INTEGER CHECK (amount_minor >= 0),
    currency                TEXT,
    claimed_appid           TEXT,
    claimed_email           TEXT,
    claimed_at              TEXT,
    created_at              TEXT NOT NULL,
    updated_at              TEXT NOT NULL,
    UNIQUE (provider, event_id)
);

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_transaction_idx
    ON app_unclaimed_store_events (
        provider, environment, transaction_key, occurred_at
    );

CREATE INDEX IF NOT EXISTS app_unclaimed_store_events_claimed_idx
    ON app_unclaimed_store_events (claimed_at);

CREATE TABLE IF NOT EXISTS app_code_request_limits (
    appid             TEXT NOT NULL,
    email             TEXT NOT NULL,
    window_started_at TEXT NOT NULL,
    request_count     INTEGER NOT NULL DEFAULT 0,
    blocked_until     TEXT,
    updated_at        TEXT NOT NULL,
    PRIMARY KEY (appid, email)
);

CREATE TABLE IF NOT EXISTS app_enrollment_tickets (
    id              TEXT PRIMARY KEY,
    user_id         TEXT NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    appid           TEXT NOT NULL,
    email           TEXT NOT NULL,
    token_hash      TEXT NOT NULL UNIQUE,
    installation_id TEXT NOT NULL,
    platform        TEXT NOT NULL,
    app_version     TEXT NOT NULL DEFAULT '',
    expires_at      TEXT NOT NULL,
    consumed_at     TEXT,
    created_at      TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS app_enrollment_tickets_user_idx
    ON app_enrollment_tickets (user_id, consumed_at, expires_at);

CREATE TABLE IF NOT EXISTS app_devices (
    id              TEXT PRIMARY KEY,
    user_id         TEXT NOT NULL REFERENCES app_users (id) ON DELETE CASCADE,
    appid           TEXT NOT NULL,
    email           TEXT NOT NULL,
    installation_id TEXT NOT NULL,
    platform        TEXT NOT NULL,
    app_version     TEXT NOT NULL DEFAULT '',
    device_name     TEXT CHECK (
        device_name IS NULL OR length(device_name) <= 120
    ),
    manufacturer   TEXT CHECK (
        manufacturer IS NULL OR length(manufacturer) <= 80
    ),
    brand          TEXT CHECK (
        brand IS NULL OR length(brand) <= 80
    ),
    model          TEXT CHECK (
        model IS NULL OR length(model) <= 120
    ),
    hardware       TEXT CHECK (
        hardware IS NULL OR length(hardware) <= 120
    ),
    system_name    TEXT CHECK (
        system_name IS NULL OR length(system_name) <= 40
    ),
    system_version TEXT CHECK (
        system_version IS NULL OR length(system_version) <= 80
    ),
    is_physical_device INTEGER CHECK (
        is_physical_device IS NULL OR is_physical_device IN (0, 1)
    ),
    created_at      TEXT NOT NULL,
    last_seen_at    TEXT NOT NULL,
    revoked_at      TEXT,
    UNIQUE (appid, installation_id)
);

CREATE INDEX IF NOT EXISTS app_devices_user_idx
    ON app_devices (user_id, revoked_at);

CREATE TABLE IF NOT EXISTS app_refresh_tokens (
    id         TEXT PRIMARY KEY,
    device_id  TEXT NOT NULL REFERENCES app_devices (id) ON DELETE CASCADE,
    token_hash TEXT NOT NULL UNIQUE,
    expires_at TEXT NOT NULL,
    created_at TEXT NOT NULL,
    revoked_at TEXT
);

CREATE INDEX IF NOT EXISTS app_refresh_tokens_device_idx
    ON app_refresh_tokens (device_id, revoked_at, expires_at);

CREATE TABLE IF NOT EXISTS app_workout_events (
    id               INTEGER PRIMARY KEY AUTOINCREMENT,
    appid            TEXT NOT NULL,
    email            TEXT NOT NULL,
    plan_id          TEXT NOT NULL,
    completed_at     TEXT NOT NULL,
    created_at       TEXT NOT NULL,
    UNIQUE (appid, email, plan_id, completed_at)
);

CREATE INDEX IF NOT EXISTS app_workout_events_user_time_idx ON app_workout_events (appid, email, completed_at DESC);
CREATE INDEX IF NOT EXISTS app_workout_events_account_idx ON app_workout_events (appid, email);

CREATE TABLE IF NOT EXISTS app_billing_movements (
    id                      INTEGER PRIMARY KEY AUTOINCREMENT,
    appid                   TEXT NOT NULL,
    email                   TEXT NOT NULL,
    store_purchase_id       TEXT,
    payment_event_id        TEXT NOT NULL,
    action                  TEXT NOT NULL CHECK (action IN (
        'purchase', 'renewal', 'cancellation', 'refund', 'grace',
        'revocation', 'restored', 'recovered', 'reactivated',
        'offer_redeemed', 'pending', 'billing_retry',
        'on_hold', 'paused', 'deferred', 'expired', 'failed',
        'refund_declined', 'refund_reversed', 'price_change_confirmed',
        'price_increase', 'renewal_extended', 'renewal_extension'
    )),
    entitlement_type        TEXT NOT NULL CHECK (entitlement_type IN ('monthly', 'annual', 'lifetime')),
    amount_minor            INTEGER CHECK (amount_minor >= 0),
    currency                TEXT,
    provider                TEXT NOT NULL CHECK (provider IN ('google_play', 'app_store')),
    provider_transaction_id TEXT NOT NULL,
    original_transaction_id TEXT NOT NULL DEFAULT '',
    product_id              TEXT NOT NULL DEFAULT '',
    purchased_at            TEXT NOT NULL,
    period_start            TEXT,
    period_end              TEXT,
    environment             TEXT NOT NULL DEFAULT 'production' CHECK (environment IN ('production', 'sandbox')),
    language                TEXT NOT NULL,
    restored                INTEGER NOT NULL DEFAULT 0 CHECK (restored IN (0, 1)),
    created_at              TEXT NOT NULL,
    UNIQUE (appid, email, provider, environment, provider_transaction_id, action)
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
