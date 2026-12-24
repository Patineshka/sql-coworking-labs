#!/bin/sh
# Проверка в отдельном проекте Compose и в отдельном временном томе.
# Не трогает существующие контейнеры или тома других проектов.
set -u
cd "$(dirname "$0")" || exit 1
mkdir -p logs
export COMPOSE_PROJECT_NAME=coworking_lab_check
export POSTGRES_PORT="${POSTGRES_PORT:-55432}"
log=logs/verification.txt
: > "$log"
run() { printf '\n$ %s\n' "$*" | tee -a "$log"; "$@" 2>&1 | tee -a "$log"; }
printf 'Проверка лабораторной. Время: %s\n' "$(date)" | tee -a "$log"
if ! docker info >/dev/null 2>&1; then echo 'Ошибка: Docker недоступен. Запустите Docker Desktop.' | tee -a "$log"; exit 1; fi
# Не удаляем никакие тома; повторный запуск можно выполнить под новым именем проекта.
if docker compose ps -a --format '{{.Name}}' 2>/dev/null | grep -q .; then
  echo 'Проект coworking_lab_check уже существует. Выберите другое имя COMPOSE_PROJECT_NAME в скрипте или проверьте предыдущий запуск.' | tee -a "$log"; exit 1
fi
docker compose up -d --wait >> "$log" 2>&1 || { cat "$log"; exit 1; }
run docker compose ps
printf '\n$ smoke.sql\n' | tee -a "$log"
docker compose exec -T db psql -v ON_ERROR_STOP=1 -U app -d coworking < queries/01_smoke.sql >> "$log" 2>&1 || { cat "$log"; exit 1; }
printf '\n$ негативный тест FK\n' | tee -a "$log"
if docker compose exec -T db psql -v ON_ERROR_STOP=1 -U app -d coworking -c "INSERT INTO booking(reference_code,room_id,user_id,starts_at,ends_at) VALUES ('BAD-FK',-1,-1,'2030-01-01 10:00+00','2030-01-01 11:00+00');" >> "$log" 2>&1; then
 echo 'ОШИБКА: неверный FK был принят' | tee -a "$log"; exit 1
fi
printf '\n$ constraints.sql (ошибки по комментариям ожидаются)\n' | tee -a "$log"
docker compose exec -T db psql -U app -d coworking < queries/02_constraints.sql >> "$log" 2>&1
printf '\nПроверка завершена. Просмотрите log: %s\n' "$log" | tee -a "$log"
printf 'Контейнеры сохранены. Для остановки: COMPOSE_PROJECT_NAME=coworking_lab_check docker compose down\n' | tee -a "$log"
