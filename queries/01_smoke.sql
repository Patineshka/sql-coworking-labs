-- Выполнять в новой базе. Последний запрос должен вызвать ошибку внешнего ключа.
SELECT version();
INSERT INTO room (code, capacity) VALUES ('A101', 4), ('A102', 6);
INSERT INTO app_user (email, full_name) VALUES ('a@example.com', 'Алиса');
SELECT * FROM room;
SELECT * FROM app_user;
-- Негативный тест FK: ожидается foreign_key_violation.
-- Выполнить отдельно:
-- INSERT INTO booking(reference_code, room_id, user_id, starts_at, ends_at)
-- VALUES ('BAD-FK', 999999, 999999, '2030-01-01 10:00+00', '2030-01-01 11:00+00');
