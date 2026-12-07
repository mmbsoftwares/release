-- Recreación destructiva del respaldo de entrenamientos.
-- Se eliminan deliberadamente todos los respaldos existentes.

BEGIN;

DROP TABLE IF EXISTS app_training_backups;

CREATE TABLE app_training_backups (
    user_id       uuid PRIMARY KEY REFERENCES app_users (id) ON DELETE CASCADE,
    payload_gzip  bytea NOT NULL,
    gzip_size_kb  integer NOT NULL DEFAULT 0 CHECK (gzip_size_kb >= 0),
    created_at    timestamptz NOT NULL DEFAULT now(),
    updated_at    timestamptz NOT NULL DEFAULT now()
);

COMMIT;
