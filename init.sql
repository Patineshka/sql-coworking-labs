-- PostgreSQL 16. Полная схема используется также как каркас практики 1.
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE TABLE app_user (
  user_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email TEXT NOT NULL UNIQUE CHECK (position('@' in email) > 1),
  full_name TEXT NOT NULL,
  manager_id BIGINT REFERENCES app_user(user_id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (manager_id IS NULL OR manager_id <> user_id)
);
CREATE TABLE room (
  room_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  capacity INTEGER NOT NULL CHECK (capacity > 0)
);
CREATE TABLE amenity (
  amenity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name TEXT NOT NULL UNIQUE
);
-- Промежуточная таблица M:N, существующая только вместе с комнатой и услугой.
CREATE TABLE room_amenity (
  room_amenity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  room_id BIGINT NOT NULL REFERENCES room(room_id) ON DELETE CASCADE,
  amenity_id BIGINT NOT NULL REFERENCES amenity(amenity_id) ON DELETE CASCADE,
  UNIQUE (room_id, amenity_id)
);
CREATE TABLE booking (
  booking_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  reference_code TEXT NOT NULL UNIQUE,
  room_id BIGINT NOT NULL REFERENCES room(room_id) ON DELETE RESTRICT,
  user_id BIGINT NOT NULL REFERENCES app_user(user_id) ON DELETE RESTRICT,
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'cancelled')),
  CHECK (starts_at < ends_at),
  CONSTRAINT booking_no_overlap EXCLUDE USING gist (
    room_id WITH =, tstzrange(starts_at, ends_at, '[)') WITH &&
  ) WHERE (status = 'active')
);
-- CASCADE удаляет зависимые назначения; RESTRICT сохраняет историю бронирований;
-- SET NULL сохраняет сотрудника при удалении его руководителя.
COMMENT ON TABLE booking IS 'Бронирования помещений; активные интервалы не пересекаются';
COMMENT ON COLUMN booking.reference_code IS 'Внешний уникальный код бронирования';
COMMENT ON COLUMN booking.status IS 'active или cancelled';
COMMENT ON TABLE room_amenity IS 'Доступные удобства комнаты';
