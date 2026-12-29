-- Carga inicial de datos para PostgreSQL/RDS.
--
-- Ejecutar despues de crear el esquema con db/script_create.sql:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_carga.sql
--
-- Las inserciones conservan ON CONFLICT DO NOTHING, por lo que pueden
-- ejecutarse nuevamente sin duplicar registros.

BEGIN;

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


INSERT INTO app_profiles (
    appid,
    name,
    icon_url,
    app_store_id,
    android_app_id
)
VALUES (
    'com.nutryxl.nutrition.app',
    'NutryXL',
    'https://nutryxl.com/assets/favicon.png',
    '6853162041',
    'com.nutryxl.nutrition.app'
)
ON CONFLICT (appid) DO NOTHING;

INSERT INTO app_push_topics (appid, language, platform, topic_code)
VALUES
    ('com.nutryxl.nutrition.app', 'es', 'all', 'nutryxl_global_es'),
    ('com.nutryxl.nutrition.app', 'es', 'android', 'nutryxl_global_es_android'),
    ('com.nutryxl.nutrition.app', 'es', 'ios', 'nutryxl_global_es_ios'),
    ('com.nutryxl.nutrition.app', 'en', 'all', 'nutryxl_global_en'),
    ('com.nutryxl.nutrition.app', 'en', 'android', 'nutryxl_global_en_android'),
    ('com.nutryxl.nutrition.app', 'en', 'ios', 'nutryxl_global_en_ios'),
    ('com.nutryxl.nutrition.app', 'pt', 'all', 'nutryxl_global_pt'),
    ('com.nutryxl.nutrition.app', 'pt', 'android', 'nutryxl_global_pt_android'),
    ('com.nutryxl.nutrition.app', 'pt', 'ios', 'nutryxl_global_pt_ios'),
    ('com.nutryxl.nutrition.app', 'it', 'all', 'nutryxl_global_it'),
    ('com.nutryxl.nutrition.app', 'it', 'android', 'nutryxl_global_it_android'),
    ('com.nutryxl.nutrition.app', 'it', 'ios', 'nutryxl_global_it_ios'),
    ('com.nutryxl.nutrition.app', 'fr', 'all', 'nutryxl_global_fr'),
    ('com.nutryxl.nutrition.app', 'fr', 'android', 'nutryxl_global_fr_android'),
    ('com.nutryxl.nutrition.app', 'fr', 'ios', 'nutryxl_global_fr_ios'),
    ('com.nutryxl.nutrition.app', 'de', 'all', 'nutryxl_global_de'),
    ('com.nutryxl.nutrition.app', 'de', 'android', 'nutryxl_global_de_android'),
    ('com.nutryxl.nutrition.app', 'de', 'ios', 'nutryxl_global_de_ios'),
    ('com.nutryxl.nutrition.app', 'ru', 'all', 'nutryxl_global_ru'),
    ('com.nutryxl.nutrition.app', 'ru', 'android', 'nutryxl_global_ru_android'),
    ('com.nutryxl.nutrition.app', 'ru', 'ios', 'nutryxl_global_ru_ios'),
    ('com.nutryxl.nutrition.app', 'uk', 'all', 'nutryxl_global_uk'),
    ('com.nutryxl.nutrition.app', 'uk', 'android', 'nutryxl_global_uk_android'),
    ('com.nutryxl.nutrition.app', 'uk', 'ios', 'nutryxl_global_uk_ios'),
    ('com.nutryxl.nutrition.app', 'pl', 'all', 'nutryxl_global_pl'),
    ('com.nutryxl.nutrition.app', 'pl', 'android', 'nutryxl_global_pl_android'),
    ('com.nutryxl.nutrition.app', 'pl', 'ios', 'nutryxl_global_pl_ios'),
    ('com.nutryxl.nutrition.app', 'nl', 'all', 'nutryxl_global_nl'),
    ('com.nutryxl.nutrition.app', 'nl', 'android', 'nutryxl_global_nl_android'),
    ('com.nutryxl.nutrition.app', 'nl', 'ios', 'nutryxl_global_nl_ios'),
    ('com.nutryxl.nutrition.app', 'tr', 'all', 'nutryxl_global_tr'),
    ('com.nutryxl.nutrition.app', 'tr', 'android', 'nutryxl_global_tr_android'),
    ('com.nutryxl.nutrition.app', 'tr', 'ios', 'nutryxl_global_tr_ios'),
    ('com.nutryxl.nutrition.app', 'id', 'all', 'nutryxl_global_id'),
    ('com.nutryxl.nutrition.app', 'id', 'android', 'nutryxl_global_id_android'),
    ('com.nutryxl.nutrition.app', 'id', 'ios', 'nutryxl_global_id_ios'),
    ('com.nutryxl.nutrition.app', 'vi', 'all', 'nutryxl_global_vi'),
    ('com.nutryxl.nutrition.app', 'vi', 'android', 'nutryxl_global_vi_android'),
    ('com.nutryxl.nutrition.app', 'vi', 'ios', 'nutryxl_global_vi_ios'),
    ('com.nutryxl.nutrition.app', 'ar', 'all', 'nutryxl_global_ar'),
    ('com.nutryxl.nutrition.app', 'ar', 'android', 'nutryxl_global_ar_android'),
    ('com.nutryxl.nutrition.app', 'ar', 'ios', 'nutryxl_global_ar_ios'),
    ('com.nutryxl.nutrition.app', 'bn', 'all', 'nutryxl_global_bn'),
    ('com.nutryxl.nutrition.app', 'bn', 'android', 'nutryxl_global_bn_android'),
    ('com.nutryxl.nutrition.app', 'bn', 'ios', 'nutryxl_global_bn_ios'),
    ('com.nutryxl.nutrition.app', 'hi', 'all', 'nutryxl_global_hi'),
    ('com.nutryxl.nutrition.app', 'hi', 'android', 'nutryxl_global_hi_android'),
    ('com.nutryxl.nutrition.app', 'hi', 'ios', 'nutryxl_global_hi_ios'),
    ('com.nutryxl.nutrition.app', 'ja', 'all', 'nutryxl_global_ja'),
    ('com.nutryxl.nutrition.app', 'ja', 'android', 'nutryxl_global_ja_android'),
    ('com.nutryxl.nutrition.app', 'ja', 'ios', 'nutryxl_global_ja_ios'),
    ('com.nutryxl.nutrition.app', 'ko', 'all', 'nutryxl_global_ko'),
    ('com.nutryxl.nutrition.app', 'ko', 'android', 'nutryxl_global_ko_android'),
    ('com.nutryxl.nutrition.app', 'ko', 'ios', 'nutryxl_global_ko_ios'),
    ('com.nutryxl.nutrition.app', 'ur', 'all', 'nutryxl_global_ur'),
    ('com.nutryxl.nutrition.app', 'ur', 'android', 'nutryxl_global_ur_android'),
    ('com.nutryxl.nutrition.app', 'ur', 'ios', 'nutryxl_global_ur_ios'),
    ('com.nutryxl.nutrition.app', 'zh', 'all', 'nutryxl_global_zh'),
    ('com.nutryxl.nutrition.app', 'zh', 'android', 'nutryxl_global_zh_android'),
    ('com.nutryxl.nutrition.app', 'zh', 'ios', 'nutryxl_global_zh_ios')
ON CONFLICT (appid, language, platform) DO NOTHING;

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

COMMIT;
