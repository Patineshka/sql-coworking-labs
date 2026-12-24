-- psql: скрипт содержит ожидаемые ошибки. Запускайте БЕЗ ON_ERROR_STOP.
-- Независимые операторы продолжаются после ожидаемых ошибок. Тестовые данные
-- удаляются в конце; идентификаторы последовательностей могут увеличиться.
-- Позитивные тесты PK, NOT NULL, UNIQUE, CHECK, DEFAULT и FK.
INSERT INTO app_user(email, full_name) VALUES ('test-constraints@example.org', 'Тест');
INSERT INTO room(code, capacity) VALUES ('TEST-CONSTRAINTS', 3);
INSERT INTO amenity(name) VALUES ('TEST-CONSTRAINTS');
INSERT INTO room_amenity(room_id, amenity_id)
SELECT r.room_id, a.amenity_id FROM room r CROSS JOIN amenity a
WHERE r.code='TEST-CONSTRAINTS' AND a.name='TEST-CONSTRAINTS';
INSERT INTO booking(reference_code, room_id, user_id, starts_at, ends_at)
SELECT 'TEST-001', r.room_id, u.user_id, '2035-01-01 10:00+00', '2035-01-01 11:00+00'
FROM room r CROSS JOIN app_user u WHERE r.code='TEST-CONSTRAINTS' AND u.email='test-constraints@example.org';
-- Соседние интервалы разрешены; DEFAULT должен дать active.
INSERT INTO booking(reference_code, room_id, user_id, starts_at, ends_at)
SELECT 'TEST-002', r.room_id, u.user_id, '2035-01-01 11:00+00', '2035-01-01 12:00+00'
FROM room r CROSS JOIN app_user u WHERE r.code='TEST-CONSTRAINTS' AND u.email='test-constraints@example.org';
SELECT reference_code, status FROM booking WHERE reference_code LIKE 'TEST-00%' ORDER BY reference_code;
-- Повтор PK: ожидается unique_violation.
INSERT INTO room(room_id, code, capacity) OVERRIDING SYSTEM VALUE SELECT room_id, 'TEST-DUP-PK', 1 FROM room WHERE code='TEST-CONSTRAINTS';
-- NOT NULL: ожидается not_null_violation.
INSERT INTO room(code, capacity) VALUES (NULL, 1);
-- UNIQUE (альтернативный ключ): ожидается unique_violation.
INSERT INTO room(code, capacity) VALUES ('TEST-CONSTRAINTS', 2);
-- FK: ожидается foreign_key_violation.
INSERT INTO room_amenity(room_id, amenity_id) VALUES (-1, -1);
-- CHECK вместимости: ожидается check_violation.
INSERT INTO room(code, capacity) VALUES ('TEST-BAD-CAPACITY', 0);
-- CHECK email: ожидается check_violation.
INSERT INTO app_user(email, full_name) VALUES ('invalid', 'Тест');
-- CHECK самоссылки: ожидается check_violation.
UPDATE app_user SET manager_id=user_id WHERE email='test-constraints@example.org';
-- CHECK статуса: ожидается check_violation.
UPDATE booking SET status='unknown' WHERE reference_code='TEST-001';
-- CHECK времени: ожидается check_violation.
UPDATE booking SET ends_at=starts_at WHERE reference_code='TEST-001';
-- UNIQUE пары M:N: ожидается unique_violation.
INSERT INTO room_amenity(room_id, amenity_id)
SELECT room_id, amenity_id FROM room_amenity WHERE room_id=(SELECT room_id FROM room WHERE code='TEST-CONSTRAINTS');
-- Пересечение: ожидается exclusion_violation.
INSERT INTO booking(reference_code, room_id, user_id, starts_at, ends_at)
SELECT 'TEST-OVERLAP', r.room_id, u.user_id, '2035-01-01 10:30+00', '2035-01-01 11:30+00'
FROM room r CROSS JOIN app_user u WHERE r.code='TEST-CONSTRAINTS' AND u.email='test-constraints@example.org';
-- RESTRICT: ожидается foreign_key_violation, пока есть бронирования.
DELETE FROM room WHERE code='TEST-CONSTRAINTS';
-- Отменённая бронь может пересекаться с активной.
INSERT INTO booking(reference_code, room_id, user_id, starts_at, ends_at, status)
SELECT 'TEST-CANCELLED', r.room_id, u.user_id, '2035-01-01 10:30+00', '2035-01-01 11:30+00', 'cancelled'
FROM room r CROSS JOIN app_user u WHERE r.code='TEST-CONSTRAINTS' AND u.email='test-constraints@example.org';
-- Очистка; CASCADE удаляет связь room_amenity.
DELETE FROM booking WHERE reference_code IN ('TEST-001','TEST-002','TEST-CANCELLED');
DELETE FROM room WHERE code='TEST-CONSTRAINTS';
SELECT count(*) AS remaining_links FROM room_amenity ra JOIN amenity a USING (amenity_id) WHERE a.name='TEST-CONSTRAINTS'; -- 0
DELETE FROM amenity WHERE name='TEST-CONSTRAINTS';
DELETE FROM app_user WHERE email='test-constraints@example.org';
