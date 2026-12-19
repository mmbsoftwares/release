-- SCRIPT PARA MODIFICACIONES
--
-- Amplia las acciones historicas de app_billing_movements y actualiza el modelo
-- de atencion al cliente para mantener las categorias por idioma.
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
-- Atencion al cliente: categorias traducidas por idioma
-- ---------------------------------------------------------------------------

-- La version anterior enlazaba los tickets solo por code. Se retira esa FK
-- antes de cambiar la clave primaria y se vuelve a crear al final del bloque.
DO $$
BEGIN
    IF to_regclass('app_support_tickets') IS NOT NULL THEN
        ALTER TABLE app_support_tickets
            DROP CONSTRAINT IF EXISTS app_support_tickets_category_code_fkey;
        ALTER TABLE app_support_tickets
            DROP CONSTRAINT IF EXISTS app_support_tickets_category_language_fkey;
    END IF;
END $$;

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

-- Migra una instalacion que ya tenia app_support_ticket_categories(code PK).
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM information_schema.columns
         WHERE table_schema = current_schema()
           AND table_name = 'app_support_ticket_categories'
           AND column_name = 'language'
    ) THEN
        ALTER TABLE app_support_ticket_categories
            ADD COLUMN language char(2);
        UPDATE app_support_ticket_categories
           SET language = 'es'
         WHERE language IS NULL;
        ALTER TABLE app_support_ticket_categories
            ALTER COLUMN language SET NOT NULL;
        ALTER TABLE app_support_ticket_categories
            DROP CONSTRAINT IF EXISTS app_support_ticket_categories_pkey;
        ALTER TABLE app_support_ticket_categories
            ADD CONSTRAINT app_support_ticket_categories_pkey
            PRIMARY KEY (code, language);
        ALTER TABLE app_support_ticket_categories
            DROP CONSTRAINT IF EXISTS app_support_ticket_categories_language_valid;
        ALTER TABLE app_support_ticket_categories
            ADD CONSTRAINT app_support_ticket_categories_language_valid CHECK (
                language IN (
                    'en', 'es', 'pt', 'it', 'ru', 'zh', 'ko', 'ja',
                    'fr', 'de', 'tr', 'hi', 'ar', 'bn', 'id', 'ur',
                    'vi', 'nl', 'pl', 'uk'
                )
            );
    END IF;
END $$;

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

UPDATE app_support_ticket_categories
   SET name = 'Pago y compras en la APP',
       updated_at = now()
 WHERE code = 'billing_subscription'
   AND language = 'es'
   AND name = 'Problema de cobro o suscripción';

-- Las categorias personalizadas de la version anterior existen solo en espanol.
-- Se replican a los 20 idiomas para que el combo siempre tenga una etiqueta.
INSERT INTO app_support_ticket_categories (
    code, language, name, sort_order, active
)
SELECT category.code, languages.language, category.name,
       category.sort_order, category.active
  FROM app_support_ticket_categories AS category
 CROSS JOIN (
     VALUES
         ('es'), ('en'), ('pt'), ('it'), ('fr'), ('de'), ('ru'), ('uk'),
         ('pl'), ('nl'), ('tr'), ('id'), ('vi'), ('ar'), ('bn'), ('hi'),
         ('ja'), ('ko'), ('ur'), ('zh')
 ) AS languages(language)
 WHERE category.language = 'es'
   AND category.code NOT IN (
       'consultation_suggestion',
       'complaint_failure_report',
       'billing_subscription'
   )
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

ALTER TABLE app_support_tickets
    ADD COLUMN IF NOT EXISTS ticket_code text;

UPDATE app_support_tickets
   SET ticket_code = 'ATN-' ||
       upper(substr(replace(id::text, '-', ''), 1, 5)) || '-' ||
       upper(substr(replace(id::text, '-', ''), 6, 5))
 WHERE ticket_code IS NULL OR btrim(ticket_code) = '';

ALTER TABLE app_support_tickets
    ALTER COLUMN ticket_code SET NOT NULL;

ALTER TABLE app_support_tickets
    DROP CONSTRAINT IF EXISTS app_support_tickets_ticket_code_key;

ALTER TABLE app_support_tickets
    ADD CONSTRAINT app_support_tickets_ticket_code_key UNIQUE (ticket_code);

ALTER TABLE app_support_tickets
    DROP CONSTRAINT IF EXISTS app_support_tickets_ticket_code_valid;

ALTER TABLE app_support_tickets
    ADD CONSTRAINT app_support_tickets_ticket_code_valid CHECK (
        ticket_code ~ '^ATN-[A-Z0-9]{5}-[A-Z0-9]{5}$'
    );

ALTER TABLE app_support_tickets
    ADD CONSTRAINT app_support_tickets_category_language_fkey
    FOREIGN KEY (category_code, language)
    REFERENCES app_support_ticket_categories (code, language)
    ON DELETE RESTRICT;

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

COMMIT;
