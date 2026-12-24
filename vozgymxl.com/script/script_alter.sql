BEGIN;

WITH targets (email, provider_id, current_appversion) AS (
    VALUES
        ('contacto@envioxl.com',             'google_play', '2.0.12+212'),
        ('martin.maldonado.s.cl@gmail.com',  'app_store',   '2.0.13+213'),
        ('maldonadovalentina370@gmail.com',  'app_store',   '2.0.9+209'),
        ('benja.maldonado321@gmail.com',     'google_play', '2.0.15+215'),
        ('mmaldonado@envioxl.com',           'google_play', '2.0.15+215')
)
UPDATE app_users AS u
SET appversion = '2.0.17+217'
FROM targets AS t
WHERE u.appid = 'com.vozgymxl.fitness.app'
  AND lower(u.email) = t.email
  AND u.provider_id = t.provider_id
  AND u.appversion = t.current_appversion
  AND u.deleted_at IS NULL
RETURNING
    u.id,
    u.email,
    u.provider_id,
    u.appversion;

COMMIT;