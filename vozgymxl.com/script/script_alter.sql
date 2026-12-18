-- SCRIPT PARA MODIFICACIONES

-- Catalogo comercial comprable por aplicacion y tienda.
-- Es idempotente y debe aplicarse con respaldo previo en produccion.

BEGIN;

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

COMMIT;
