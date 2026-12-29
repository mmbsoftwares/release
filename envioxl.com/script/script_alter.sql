INSERT INTO app_store_plans (
    appid, store, plan_code, product_id, base_plan_id, sort_order
)
VALUES
    ('com.nutryxl.nutrition.app', 'google_play', 'monthly', 'nutryxl_premium', 'monthly', 10),
    ('com.nutryxl.nutrition.app', 'google_play', 'annual', 'nutryxl_premium', 'annual', 20),
    ('com.nutryxl.nutrition.app', 'google_play', 'lifetime', 'nutryxl_lifetime', '', 30),
    ('com.nutryxl.nutrition.app', 'app_store', 'monthly', 'nutryxl_monthly', '', 10),
    ('com.nutryxl.nutrition.app', 'app_store', 'annual', 'nutryxl_annual', '', 20),
    ('com.nutryxl.nutrition.app', 'app_store', 'lifetime', 'nutryxl_lifetime', '', 30)
ON CONFLICT (appid, store, plan_code) DO NOTHING;