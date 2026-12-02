-- Migracion de PostgreSQL para contar rutinas en lugar de ejercicios.
--
-- Ejecutar una sola vez, con el API detenido, antes de iniciar el nuevo
-- binario:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_alter_rutinas.sql
--
-- Los registros historicos se agrupan por plan y fecha UTC para mantener el
-- consumo que ya tenian los usuarios. Despues de copiarlos, la tabla anterior
-- app_exercise_events se elimina. Este script puede borrarse tras aplicarlo.

BEGIN;

CREATE TABLE IF NOT EXISTS app_workout_events (
    id               bigint      GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    appid            text        NOT NULL,
    email            text        NOT NULL,
    plan_id          text        NOT NULL,
    completed_at     timestamptz NOT NULL,
    created_at       timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT app_workout_events_identity_key UNIQUE (appid, email, plan_id, completed_at),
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

INSERT INTO app_workout_events (appid, email, plan_id, completed_at, created_at)
SELECT
    appid,
    email,
    plan_id,
    min(completed_at),
    min(created_at)
FROM app_exercise_events
GROUP BY appid, email, plan_id, (completed_at AT TIME ZONE 'UTC')::date
ON CONFLICT (appid, email, plan_id, completed_at) DO NOTHING;

DROP TABLE IF EXISTS app_exercise_events;

COMMIT;
