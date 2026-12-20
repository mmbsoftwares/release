-- Carga local completa de VozGymXL sobre el esquema de script_sqllite.sql.
--
-- Inserta el catalogo de planes, usuarios, derechos, eventos de pago, cuentas
-- comerciales, compras canonicas, alias de tienda y actividad de los casos
-- @test.com presentes en la base local de desarrollo.
-- Puede ejecutarse nuevamente: reemplaza solo los datos de prueba.
--
--     sqlite3 db/vozgymxl.db < db/script_sqllite_carga.sql

PRAGMA foreign_keys = ON;
BEGIN IMMEDIATE;

DELETE FROM app_store_plans
 WHERE appid = 'com.vozgymxl.fitness.app';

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

UPDATE app_profiles
   SET app_store_id = CASE
                          WHEN app_store_id IS NULL OR trim(app_store_id) = ''
                          THEN '6816765214'
                          ELSE app_store_id
                      END,
       android_app_id = CASE
                            WHEN android_app_id IS NULL OR trim(android_app_id) = ''
                            THEN 'com.vozgymxl.fitness.app'
                            ELSE android_app_id
                        END,
       updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now')
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND (
       app_store_id IS NULL OR trim(app_store_id) = ''
       OR android_app_id IS NULL OR trim(android_app_id) = ''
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

DELETE FROM app_billing_movements
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

DELETE FROM app_unclaimed_store_events
 WHERE claimed_appid = 'com.vozgymxl.fitness.app'
   AND claimed_email LIKE '%@test.com';

DELETE FROM app_workout_events
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

DELETE FROM app_code_request_limits
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

DELETE FROM app_payment_events
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

DELETE FROM app_entitlements
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

DELETE FROM app_store_purchases
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND (
       billing_account_id IN (
           SELECT billing_account_id
             FROM app_billing_account_users
            WHERE appid = 'com.vozgymxl.fitness.app'
              AND email LIKE '%@test.com'
       )
       OR billing_account_id IN (
           SELECT id
             FROM app_billing_accounts
            WHERE appid = 'com.vozgymxl.fitness.app'
              AND primary_email LIKE '%@test.com'
       )
   );

DELETE FROM app_billing_account_users
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

DELETE FROM app_billing_accounts
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND primary_email LIKE '%@test.com';

DELETE FROM app_users
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com';

INSERT INTO app_store_plans (
    appid, store, plan_code, product_id, base_plan_id, sort_order,
    active, created_at, updated_at
)
VALUES
    ('com.vozgymxl.fitness.app', 'google_play', 'monthly', 'vozgymxl_premium', 'monthly', 10,
     1, strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
     strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
    ('com.vozgymxl.fitness.app', 'google_play', 'annual', 'vozgymxl_premium', 'annual', 20,
     1, strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
     strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
    ('com.vozgymxl.fitness.app', 'google_play', 'lifetime', 'vozgymxl_lifetime', '', 30,
     1, strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
     strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
    ('com.vozgymxl.fitness.app', 'app_store', 'monthly', 'vozgymxl_monthly', '', 10,
     1, strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
     strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
    ('com.vozgymxl.fitness.app', 'app_store', 'annual', 'vozgymxl_annual', '', 20,
     1, strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
     strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
    ('com.vozgymxl.fitness.app', 'app_store', 'lifetime', 'vozgymxl_lifetime', '', 30,
     1, strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
     strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z');

WITH test_clients(email) AS (
    VALUES
        ('free.zero@test.com'),
        ('free.one@test.com'),
        ('free.two@test.com'),
        ('free.limit@test.com'),
        ('free.sameday@test.com'),
        ('google.monthly.active@test.com'),
        ('google.monthly.active-used@test.com'),
        ('google.monthly.cancelled@test.com'),
        ('google.monthly.grace@test.com'),
        ('google.monthly.billing-retry@test.com'),
        ('google.monthly.on-hold@test.com'),
        ('google.monthly.paused@test.com'),
        ('google.monthly.pending@test.com'),
        ('google.monthly.expired@test.com'),
        ('google.monthly.refunded@test.com'),
        ('google.monthly.revoked@test.com'),
        ('google.monthly.failed@test.com'),
        ('google.annual.active@test.com'),
        ('google.annual.cancelled@test.com'),
        ('google.annual.grace@test.com'),
        ('google.annual.billing-retry@test.com'),
        ('google.annual.expired@test.com'),
        ('google.lifetime.active@test.com'),
        ('google.lifetime.refunded@test.com'),
        ('google.lifetime.revoked@test.com'),
        ('apple.monthly.active@test.com'),
        ('apple.monthly.cancelled@test.com'),
        ('apple.monthly.grace@test.com'),
        ('apple.monthly.billing-retry@test.com'),
        ('apple.monthly.pending@test.com'),
        ('apple.monthly.expired@test.com'),
        ('apple.monthly.refunded@test.com'),
        ('apple.monthly.revoked@test.com'),
        ('apple.annual.active@test.com'),
        ('apple.annual.cancelled@test.com'),
        ('apple.annual.grace@test.com'),
        ('apple.annual.expired@test.com'),
        ('apple.lifetime.active@test.com'),
        ('apple.lifetime.refunded@test.com'),
        ('apple.lifetime.revoked@test.com'),
        ('apple.restored@test.com'),
        ('legacy.active@test.com'),
        ('manual.lifetime.active@test.com'),
        ('priority.annual@test.com'),
        ('priority.lifetime@test.com'),
        ('crossstore.priority@test.com')
)
INSERT INTO app_users (
    id, appid, applanguage, email, name, sex, age, experience,
    device_country, device_os, device_os_version, provider_id, terms_accepted,
    terms_accepted_at, email_verified, email_verified_at, last_registered_at,
    origin_ip, user_agent, created_at, updated_at
)
SELECT
    'test-' || replace(email, '@test.com', ''),
    'com.vozgymxl.fitness.app',
    'es',
    email,
    'Test ' || replace(email, '@test.com', ''),
    'female',
    30,
    'intermediate',
    'CL',
    CASE WHEN email LIKE 'apple.%' THEN 'ios' ELSE 'android' END,
    'test',
    CASE WHEN email LIKE 'apple.%' THEN 'app_store' ELSE 'google_play' END,
    1,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    1,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    '127.0.0.1',
    'vozgymxl-seed',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'
FROM test_clients;

WITH test_entitlements (
    email, entitlement_type, status, source, product_id, provider_reference,
    active_until, grace_until, provider_status, environment,
    original_transaction_id, base_plan_id, auto_renewing, last_event_at
) AS (
    VALUES
        -- Google Play mensual.
        ('google.monthly.active@test.com', 'monthly', 'active', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-active', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-google-monthly-active', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.active-used@test.com', 'monthly', 'active', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-active-used', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-google-monthly-active-used', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.cancelled@test.com', 'monthly', 'cancelled', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-cancelled', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+15 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_CANCELED', 'sandbox', 'token-google-monthly-cancelled', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.grace@test.com', 'monthly', 'grace', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-grace', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-2 days') || '.000000000Z',
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '+5 days') || '.000000000Z',
         'SUBSCRIPTION_STATE_IN_GRACE_PERIOD', 'sandbox', 'token-google-monthly-grace', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.billing-retry@test.com', 'monthly', 'billing_retry', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-billing-retry', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+5 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-google-monthly-billing-retry', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.on-hold@test.com', 'monthly', 'on_hold', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-on-hold', NULL, NULL,
         'SUBSCRIPTION_STATE_ON_HOLD', 'sandbox', 'token-google-monthly-on-hold', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.paused@test.com', 'monthly', 'paused', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-paused', NULL, NULL,
         'SUBSCRIPTION_STATE_PAUSED', 'sandbox', 'token-google-monthly-paused', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.pending@test.com', 'monthly', 'pending', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-pending', NULL, NULL,
         'SUBSCRIPTION_STATE_PENDING', 'sandbox', 'token-google-monthly-pending', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.expired@test.com', 'monthly', 'expired', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-expired', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_EXPIRED', 'sandbox', 'token-google-monthly-expired', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z'),
        ('google.monthly.refunded@test.com', 'monthly', 'refunded', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-refunded', NULL, NULL,
         'REFUNDED', 'sandbox', 'token-google-monthly-refunded', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.revoked@test.com', 'monthly', 'revoked', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-revoked', NULL, NULL,
         'REVOKED', 'sandbox', 'token-google-monthly-revoked', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.monthly.failed@test.com', 'monthly', 'failed', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-monthly-failed', NULL, NULL,
         'SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED', 'sandbox', 'token-google-monthly-failed', 'monthly', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),

        -- Google Play anual.
        ('google.annual.active@test.com', 'annual', 'active', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-annual-active', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+365 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-google-annual-active', 'annual', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.annual.cancelled@test.com', 'annual', 'cancelled', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-annual-cancelled', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+180 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_CANCELED', 'sandbox', 'token-google-annual-cancelled', 'annual', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.annual.grace@test.com', 'annual', 'grace', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-annual-grace', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-2 days') || '.000000000Z',
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '+5 days') || '.000000000Z',
         'SUBSCRIPTION_STATE_IN_GRACE_PERIOD', 'sandbox', 'token-google-annual-grace', 'annual', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.annual.billing-retry@test.com', 'annual', 'billing_retry', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-annual-billing-retry', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+7 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-google-annual-billing-retry', 'annual', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.annual.expired@test.com', 'annual', 'expired', 'google_play', 'vozgymxl_premium',
         'GPA-test-google-annual-expired', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_EXPIRED', 'sandbox', 'token-google-annual-expired', 'annual', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z'),

        -- Google Play perpetua.
        ('google.lifetime.active@test.com', 'lifetime', 'active', 'google_play', 'vozgymxl_lifetime',
         'GPA-test-google-lifetime-active', NULL, NULL,
         'PURCHASED', 'sandbox', 'token-google-lifetime-active', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.lifetime.refunded@test.com', 'lifetime', 'refunded', 'google_play', 'vozgymxl_lifetime',
         'GPA-test-google-lifetime-refunded', NULL, NULL,
         'REFUNDED', 'sandbox', 'token-google-lifetime-refunded', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('google.lifetime.revoked@test.com', 'lifetime', 'revoked', 'google_play', 'vozgymxl_lifetime',
         'GPA-test-google-lifetime-revoked', NULL, NULL,
         'REVOKED', 'sandbox', 'token-google-lifetime-revoked', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),

        -- App Store mensual.
        ('apple.monthly.active@test.com', 'monthly', 'active', 'app_store', 'vozgymxl_monthly',
         '2000000000002001', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+30 days') || '.000000000Z', NULL,
         'apple_subscription_status_1', 'sandbox', 'original-apple-monthly-active', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.monthly.cancelled@test.com', 'monthly', 'cancelled', 'app_store', 'vozgymxl_monthly',
         '2000000000002002', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+15 days') || '.000000000Z', NULL,
         'AUTO_RENEW_DISABLED', 'sandbox', 'original-apple-monthly-cancelled', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.monthly.grace@test.com', 'monthly', 'grace', 'app_store', 'vozgymxl_monthly',
         '2000000000002003', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-2 days') || '.000000000Z',
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '+5 days') || '.000000000Z',
         'DID_FAIL_TO_RENEW', 'sandbox', 'original-apple-monthly-grace', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.monthly.billing-retry@test.com', 'monthly', 'billing_retry', 'app_store', 'vozgymxl_monthly',
         '2000000000002004', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+5 days') || '.000000000Z', NULL,
         'BILLING_RETRY', 'sandbox', 'original-apple-monthly-billing-retry', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.monthly.pending@test.com', 'monthly', 'pending', 'app_store', 'vozgymxl_monthly',
         '2000000000002005', NULL, NULL,
         'PENDING', 'sandbox', 'original-apple-monthly-pending', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.monthly.expired@test.com', 'monthly', 'expired', 'app_store', 'vozgymxl_monthly',
         '2000000000002006', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z', NULL,
         'EXPIRED', 'sandbox', 'original-apple-monthly-expired', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z'),
        ('apple.monthly.refunded@test.com', 'monthly', 'refunded', 'app_store', 'vozgymxl_monthly',
         '2000000000002007', NULL, NULL,
         'REFUND', 'sandbox', 'original-apple-monthly-refunded', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.monthly.revoked@test.com', 'monthly', 'revoked', 'app_store', 'vozgymxl_monthly',
         '2000000000002008', NULL, NULL,
         'REVOKE', 'sandbox', 'original-apple-monthly-revoked', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),

        -- App Store anual.
        ('apple.annual.active@test.com', 'annual', 'active', 'app_store', 'vozgymxl_annual',
         '2000000000003001', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+365 days') || '.000000000Z', NULL,
         'apple_subscription_status_1', 'sandbox', 'original-apple-annual-active', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.annual.cancelled@test.com', 'annual', 'cancelled', 'app_store', 'vozgymxl_annual',
         '2000000000003002', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+180 days') || '.000000000Z', NULL,
         'AUTO_RENEW_DISABLED', 'sandbox', 'original-apple-annual-cancelled', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.annual.grace@test.com', 'annual', 'grace', 'app_store', 'vozgymxl_annual',
         '2000000000003003', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-2 days') || '.000000000Z',
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '+5 days') || '.000000000Z',
         'DID_FAIL_TO_RENEW', 'sandbox', 'original-apple-annual-grace', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.annual.expired@test.com', 'annual', 'expired', 'app_store', 'vozgymxl_annual',
         '2000000000003004', strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z', NULL,
         'EXPIRED', 'sandbox', 'original-apple-annual-expired', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now', '-30 days') || '.000000000Z'),
        ('apple.restored@test.com', 'annual', 'active', 'app_store', 'vozgymxl_annual',
         '2000000000003005', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+300 days') || '.000000000Z', NULL,
         'RESTORED', 'sandbox', 'original-apple-restored', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),

        -- App Store perpetua.
        ('apple.lifetime.active@test.com', 'lifetime', 'active', 'app_store', 'vozgymxl_lifetime',
         '2000000000004001', NULL, NULL,
         'PURCHASED', 'sandbox', 'original-apple-lifetime-active', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.lifetime.refunded@test.com', 'lifetime', 'refunded', 'app_store', 'vozgymxl_lifetime',
         '2000000000004002', NULL, NULL,
         'REFUND', 'sandbox', 'original-apple-lifetime-refunded', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('apple.lifetime.revoked@test.com', 'lifetime', 'revoked', 'app_store', 'vozgymxl_lifetime',
         '2000000000004003', NULL, NULL,
         'REVOKE', 'sandbox', 'original-apple-lifetime-revoked', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),

        -- Clientes especiales y acumulación de derechos.
        ('legacy.active@test.com', 'lifetime', 'active', 'legacy', '',
         'legacy-test-client', NULL, NULL,
         'active', 'production', 'legacy-test-client', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('manual.lifetime.active@test.com', 'lifetime', 'active', 'manual', 'vozgymxl_lifetime',
         'manual-test-lifetime', NULL, NULL,
         'active', 'production', 'manual-test-lifetime', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('priority.annual@test.com', 'monthly', 'active', 'google_play', 'vozgymxl_premium',
         'GPA-test-priority-monthly', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-priority-monthly', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('priority.annual@test.com', 'annual', 'active', 'app_store', 'vozgymxl_annual',
         '2000000000005001', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+300 days') || '.000000000Z', NULL,
         'apple_subscription_status_1', 'sandbox', 'original-priority-annual', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('priority.lifetime@test.com', 'monthly', 'active', 'google_play', 'vozgymxl_premium',
         'GPA-test-priority-lifetime-monthly', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-priority-lifetime-monthly', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('priority.lifetime@test.com', 'annual', 'active', 'app_store', 'vozgymxl_annual',
         '2000000000005002', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+300 days') || '.000000000Z', NULL,
         'apple_subscription_status_1', 'sandbox', 'original-priority-lifetime-annual', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('priority.lifetime@test.com', 'lifetime', 'active', 'manual', 'vozgymxl_lifetime',
         'manual-priority-lifetime', NULL, NULL,
         'active', 'production', 'manual-priority-lifetime', '', 0,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('crossstore.priority@test.com', 'monthly', 'active', 'google_play', 'vozgymxl_premium',
         'GPA-test-crossstore-monthly', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+30 days') || '.000000000Z', NULL,
         'SUBSCRIPTION_STATE_ACTIVE', 'sandbox', 'token-crossstore-monthly', 'monthly', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'),
        ('crossstore.priority@test.com', 'annual', 'active', 'app_store', 'vozgymxl_annual',
         '2000000000005003', strftime('%Y-%m-%dT%H:%M:%S', 'now', '+300 days') || '.000000000Z', NULL,
         'apple_subscription_status_1', 'sandbox', 'original-crossstore-annual', '', 1,
         strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z')
)
INSERT INTO app_entitlements (
    appid, email, entitlement_type, status, source, product_id,
    provider_reference, active_until, grace_until, provider_status,
    environment, original_transaction_id, base_plan_id, auto_renewing,
    last_event_at, created_at, updated_at
)
SELECT
    'com.vozgymxl.fitness.app',
    email,
    entitlement_type,
    status,
    source,
    product_id,
    provider_reference,
    active_until,
    grace_until,
    provider_status,
    environment,
    original_transaction_id,
    base_plan_id,
    auto_renewing,
    last_event_at,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'
FROM test_entitlements;

INSERT INTO app_payment_events (
    appid, email, event_id, provider, provider_transaction_id, product_id,
    entitlement_type, status, occurred_at, period_start, period_end,
    grace_until, provider_status, environment, original_transaction_id,
    base_plan_id, auto_renewing, restored, linked_transaction_id, created_at
)
SELECT
    appid,
    email,
    'seed-' || entitlement_type,
    source,
    provider_reference,
    product_id,
    entitlement_type,
    status,
    last_event_at,
    NULL,
    active_until,
    grace_until,
    provider_status,
    environment,
    original_transaction_id,
    base_plan_id,
    auto_renewing,
    CASE WHEN email = 'apple.restored@test.com' THEN 1 ELSE 0 END,
    '',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'
FROM app_entitlements
WHERE appid = 'com.vozgymxl.fitness.app'
  AND email LIKE '%@test.com';

-- Cuentas comerciales canonicas, una por aplicacion, tienda y correo.
INSERT INTO app_billing_accounts (
    id, appid, provider, primary_email, created_at, updated_at
)
SELECT
    lower(hex(randomblob(16))),
    source_accounts.appid,
    source_accounts.provider,
    source_accounts.email,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'
FROM (
    SELECT DISTINCT appid, source AS provider, lower(email) AS email
      FROM app_entitlements
     WHERE appid = 'com.vozgymxl.fitness.app'
       AND email LIKE '%@test.com'
       AND source IN ('google_play', 'app_store')
) AS source_accounts;

INSERT INTO app_billing_account_users (
    billing_account_id, appid, email, provider, created_at, revoked_at
)
SELECT
    id,
    appid,
    primary_email,
    provider,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    NULL
FROM app_billing_accounts
WHERE appid = 'com.vozgymxl.fitness.app'
  AND primary_email LIKE '%@test.com';

-- Compras canonicas construidas desde los derechos de tienda de prueba.
INSERT INTO app_store_purchases (
    id, billing_account_id, appid, provider, environment, entitlement_type,
    status, product_id, provider_reference, original_transaction_id,
    active_until, grace_until, provider_status, base_plan_id, auto_renewing,
    last_event_at, created_at, updated_at
)
SELECT
    lower(hex(randomblob(16))),
    account.id,
    entitlement.appid,
    entitlement.source,
    entitlement.environment,
    entitlement.entitlement_type,
    entitlement.status,
    entitlement.product_id,
    entitlement.provider_reference,
    entitlement.original_transaction_id,
    entitlement.active_until,
    entitlement.grace_until,
    entitlement.provider_status,
    entitlement.base_plan_id,
    entitlement.auto_renewing,
    entitlement.last_event_at,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z',
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'
FROM app_entitlements AS entitlement
JOIN app_billing_accounts AS account
  ON account.appid = entitlement.appid
 AND account.provider = entitlement.source
 AND account.primary_email = lower(entitlement.email)
WHERE entitlement.appid = 'com.vozgymxl.fitness.app'
  AND entitlement.email LIKE '%@test.com'
  AND entitlement.source IN ('google_play', 'app_store');

INSERT INTO app_store_purchase_identifiers (
    appid, provider, environment, identifier_kind, identifier_value,
    store_purchase_id, created_at
)
SELECT
    purchase.appid,
    purchase.provider,
    purchase.environment,
    CASE purchase.provider
        WHEN 'app_store' THEN 'apple_original_transaction_id'
        ELSE 'google_purchase_token'
    END,
    purchase.original_transaction_id,
    purchase.id,
    strftime('%Y-%m-%dT%H:%M:%S', 'now') || '.000000000Z'
FROM app_store_purchases AS purchase
JOIN app_billing_accounts AS account
  ON account.id = purchase.billing_account_id
 AND account.appid = purchase.appid
WHERE purchase.appid = 'com.vozgymxl.fitness.app'
  AND purchase.original_transaction_id <> ''
  AND account.primary_email LIKE '%@test.com';

UPDATE app_entitlements
   SET store_purchase_id = (
       SELECT purchase.id
         FROM app_store_purchases AS purchase
         JOIN app_store_purchase_identifiers AS identifier
           ON identifier.store_purchase_id = purchase.id
        WHERE identifier.appid = app_entitlements.appid
          AND identifier.provider = app_entitlements.source
          AND identifier.environment = app_entitlements.environment
          AND identifier.identifier_value = app_entitlements.original_transaction_id
        LIMIT 1
   )
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com'
   AND source IN ('google_play', 'app_store');

UPDATE app_payment_events
   SET store_purchase_id = (
       SELECT purchase.id
         FROM app_store_purchases AS purchase
         JOIN app_store_purchase_identifiers AS identifier
           ON identifier.store_purchase_id = purchase.id
        WHERE identifier.appid = app_payment_events.appid
          AND identifier.provider = app_payment_events.provider
          AND identifier.environment = app_payment_events.environment
          AND identifier.identifier_value = app_payment_events.original_transaction_id
        LIMIT 1
   )
 WHERE appid = 'com.vozgymxl.fitness.app'
   AND email LIKE '%@test.com'
   AND provider IN ('google_play', 'app_store');

WITH test_workouts (email, plan_id, days_ago, minutes_ago) AS (
    VALUES
        -- Una rutina gratuita consumida.
        ('free.one@test.com', 'free-plan-1', 3, 0),
        -- Dos rutinas gratuitas consumidas.
        ('free.two@test.com', 'free-plan-1', 2, 0),
        ('free.two@test.com', 'free-plan-2', 1, 0),
        -- Tres rutinas: la cuota gratuita queda agotada.
        ('free.limit@test.com', 'free-plan-1', 3, 0),
        ('free.limit@test.com', 'free-plan-2', 2, 0),
        ('free.limit@test.com', 'free-plan-3', 1, 0),
        -- Rutina libre de la carga demo existente.
        ('free.sameday@test.com', 'free-plan-1', 1, 0),
        -- Cliente premium: el límite gratuito no debe bloquearlo.
        ('google.monthly.active-used@test.com', 'premium-plan-1', 4, 0),
        ('google.monthly.active-used@test.com', 'premium-plan-2', 3, 0),
        ('google.monthly.active-used@test.com', 'premium-plan-3', 2, 0),
        ('google.monthly.active-used@test.com', 'premium-plan-4', 1, 0)
)
INSERT INTO app_workout_events (
    appid, email, plan_id, completed_at, created_at
)
SELECT
    'com.vozgymxl.fitness.app',
    email,
    plan_id,
    strftime('%Y-%m-%dT%H:%M:%S', 'now', printf('-%d days', days_ago), printf('-%d minutes', minutes_ago)) || '.000000000Z',
    strftime('%Y-%m-%dT%H:%M:%S', 'now', printf('-%d days', days_ago), printf('-%d minutes', minutes_ago)) || '.000000000Z'
FROM test_workouts;

COMMIT;
