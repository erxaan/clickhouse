# Анализ логов веб-сервиса с ClickHouse

Проект для анализа логов веб-сервиса с использованием ClickHouse в Docker.

## Быстрый старт

### Автоматическая инициализация 

```bash
# 1. Генерация данных (если еще не созданы)
make generate-data

# 2. Запуск с автоматической инициализацией
docker-compose up -d
docker-compose --profile init run --rm init

# 3. Анализ
make analysis
```

### Ручной запуск

```bash
# 1. Запустить ClickHouse
docker-compose up -d

# 2. Создать таблицу
docker-compose exec -T clickhouse clickhouse-client < sql/01_init.sql

# 3. Загрузить данные
tail -n +2 data/logs.csv | docker-compose exec -T clickhouse clickhouse-client --query="INSERT INTO web_logs FORMAT CSV"

# 4. Выполнить анализ
docker-compose exec -T clickhouse clickhouse-client < sql/02_analysis.sql
```

## Структура данных

Таблица `web_logs`:
- `timestamp` DateTime
- `user_id` UInt64
- `url` LowCardinality(String) - оптимизировано для группировок
- `response_time` UInt32
- `status_code` UInt16

**Оптимизации:**
- Партиционирование по месяцам (`PARTITION BY toYYYYMM(timestamp)`)
- Ключ сортировки: `(toDate(timestamp), url, user_id, timestamp)` для эффективных запросов

## Команды

```bash
make up            # Запустить ClickHouse
make down          # Остановить
make init          # Инициализировать БД
make analysis      # Анализ данных
make optimize      # Оптимизация
make test          # Проверка
make clean         # Удалить данные
```

## Анализ данных

4 основных запроса:

1. **Количество запросов за каждый день**
```sql
SELECT toDate(timestamp) AS date, COUNT(*) AS total_requests
FROM web_logs GROUP BY date ORDER BY date DESC;
```

2. **Среднее время ответа для каждого URL**
```sql
SELECT url, AVG(response_time) AS avg_response_time_ms
FROM web_logs GROUP BY url ORDER BY avg_response_time_ms DESC;
```

3. **Количество запросов с ошибками (4xx и 5xx)**
```sql
SELECT CASE 
    WHEN status_code >= 400 AND status_code < 500 THEN '4xx'
    WHEN status_code >= 500 THEN '5xx'
    ELSE 'Success' END AS error_category,
    COUNT(*) AS request_count
FROM web_logs GROUP BY error_category;
```

4. **Топ-10 пользователей**
```sql
SELECT user_id, COUNT(*) AS request_count
FROM web_logs GROUP BY user_id ORDER BY request_count DESC LIMIT 10;
```

## Доступ

- HTTP: http://localhost:8123
- Клиент: `docker-compose exec clickhouse clickhouse-client`

```bash
# Подключение
docker-compose exec clickhouse clickhouse-client

# Загрузка данных
./scripts/load_data.sh

# Анализ
docker-compose exec -T clickhouse clickhouse-client < sql/02_analysis.sql
```

## Ожидаемые результаты

### Проверка загрузки данных

После выполнения `make init` или ручной загрузки:

```sql
SELECT COUNT(*) as total_records FROM web_logs;
```

**Пример вывода:**
```
total_records
─────────────
        10000
```

### Пример результатов анализа

#### 1. Количество запросов за каждый день

```sql
SELECT toDate(timestamp) AS date, COUNT(*) AS total_requests
FROM web_logs GROUP BY date ORDER BY date DESC LIMIT 5;
```

**Пример вывода:**
```
date       | total_requests
───────────┼───────────────
2024-12-15 |           342
2024-12-14 |           298
2024-12-13 |           315
2024-12-12 |           287
2024-12-11 |           301
```

#### 2. Среднее время ответа для каждого URL

```sql
SELECT url, AVG(response_time) AS avg_response_time_ms
FROM web_logs GROUP BY url ORDER BY avg_response_time_ms DESC LIMIT 5;
```

**Пример вывода:**
```
url              | avg_response_time_ms
─────────────────┼─────────────────────
/api/reports     |             2456.32
/api/analytics   |             1892.15
/api/search      |             1234.67
/api/payment     |              456.23
/api/products    |              234.12
```

#### 3. Количество запросов с ошибками

```sql
SELECT 
    CASE 
        WHEN status_code >= 400 AND status_code < 500 THEN '4xx'
        WHEN status_code >= 500 THEN '5xx'
        ELSE 'Success'
    END AS error_category,
    COUNT(*) AS request_count
FROM web_logs GROUP BY error_category;
```

**Пример вывода:**
```
error_category | request_count
───────────────┼──────────────
Success        |          9000
4xx            |           750
5xx            |           250
```

#### 4. Топ-10 пользователей по количеству запросов

```sql
SELECT user_id, COUNT(*) AS request_count
FROM web_logs GROUP BY user_id ORDER BY request_count DESC LIMIT 10;
```

**Пример вывода:**
```
user_id | request_count
────────┼──────────────
    123 |            45
    456 |            42
    789 |            38
    234 |            35
    567 |            33
```

### Проверка работоспособности

```bash
# Проверить статус контейнеров
make status

# Проверить подключение и данные
make test
```

**Ожидаемый вывод `make test`:**
```
ClickHouse запущен
Подключение работает
10000
```

## Выводы 

1. **Распределение запросов**: Большинство запросов успешные (~90%), соответствует генерации данных
2. **Производительность**: Тяжёлые эндпоинты (`/api/reports`, `/api/analytics`) имеют значительно большее время ответа
3. **Ошибки**: Клиентские ошибки (4xx) встречаются чаще серверных (5xx)
4. **Пользовательская активность**: Распределение запросов по пользователям неравномерное
