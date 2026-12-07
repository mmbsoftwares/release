-- Alteraciones de compatibilidad para fullaccess, respaldos y dispositivos.
--
-- Ejecutar despues de los scripts de creacion:
--
--     psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/script_alter.sql
--
-- Es idempotente. No modifica datos comerciales existentes.

BEGIN;

-- Acceso legado de por vida. Solo se modifica directamente en la base:
-- NULL o 0 conserva el flujo normal y 1 devuelve lifetime activo.
ALTER TABLE app_users
    ADD COLUMN IF NOT EXISTS fullaccess integer
        CHECK (fullaccess IS NULL OR fullaccess IN (0, 1));

-- Respaldo vigente de entrenamientos. Una fila por usuario y sin historial.
CREATE TABLE IF NOT EXISTS app_training_backups (
    user_id    uuid        PRIMARY KEY REFERENCES app_users (id) ON DELETE CASCADE,
    payload    json        NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT app_training_backups_payload_type CHECK (
        json_typeof(payload) IN ('object', 'array')
    )
);

-- Metadatos opcionales del dispositivo. Los clientes existentes no los envían
-- y las filas históricas permanecen en NULL.
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS device_name text
        CHECK (device_name IS NULL OR char_length(device_name) <= 120);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS manufacturer text
        CHECK (manufacturer IS NULL OR char_length(manufacturer) <= 80);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS brand text
        CHECK (brand IS NULL OR char_length(brand) <= 80);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS model text
        CHECK (model IS NULL OR char_length(model) <= 120);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS hardware text
        CHECK (hardware IS NULL OR char_length(hardware) <= 120);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS system_name text
        CHECK (system_name IS NULL OR char_length(system_name) <= 40);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS system_version text
        CHECK (system_version IS NULL OR char_length(system_version) <= 80);
ALTER TABLE app_devices
    ADD COLUMN IF NOT EXISTS is_physical_device boolean;

COMMIT;
