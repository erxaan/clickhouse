.PHONY: up down logs init generate-data analysis optimize clean restart status test help

help:
	@echo "make up          - Запустить ClickHouse"
	@echo "make down        - Остановить контейнеры"
	@echo "make init        - Инициализировать БД и загрузить данные"
	@echo "make logs        - Показать логи"
	@echo "make generate-data - Сгенерировать тестовые данные"
	@echo "make analysis    - Выполнить анализ"
	@echo "make optimize    - Применить оптимизации"
	@echo "make status      - Статус контейнеров"
	@echo "make test        - Проверить подключение"
	@echo "make clean       - Удалить все данные"
	@echo "make restart     - Перезапустить"

up:
	docker-compose up -d

down:
	docker-compose down

logs:
	docker-compose logs -f clickhouse

init:
	docker-compose up -d clickhouse
	docker-compose --profile init run --rm init

generate-data:
	python3 scripts/generate_logs.py
	@if [ -f logs.csv ]; then mv logs.csv data/; fi
	@if [ -f logs.jsonl ]; then mv logs.jsonl data/; fi

analysis:
	docker-compose exec -T clickhouse clickhouse-client < sql/02_analysis.sql

optimize:
	docker-compose exec -T clickhouse clickhouse-client < sql/03_optimize.sql

status:
	docker-compose ps
	@docker-compose exec -T clickhouse clickhouse-client --query="SELECT 'OK' as status" 2>/dev/null || echo "ClickHouse не доступен"

test:
	@docker-compose ps | grep -q clickhouse && echo "ClickHouse запущен" || echo "ClickHouse не запущен"
	@docker-compose exec -T clickhouse clickhouse-client --query="SELECT 1" > /dev/null 2>&1 && echo "Подключение работает" || echo "Ошибка подключения"
	@docker-compose exec -T clickhouse clickhouse-client --query="SELECT COUNT(*) FROM web_logs" 2>/dev/null || echo "Таблица пуста"

clean:
	docker-compose down -v

restart: down up
