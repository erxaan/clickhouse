-- Оптимизированная таблица с партиционированием по месяцам
CREATE TABLE IF NOT EXISTS web_logs_optimized (
    timestamp DateTime,
    user_id UInt64,
    url LowCardinality(String),
    response_time UInt32,
    status_code UInt16
) ENGINE = MergeTree()
PARTITION BY toYYYYMM(timestamp)
ORDER BY (toDate(timestamp), url, user_id, timestamp)
SETTINGS index_granularity = 8192;

-- Партиционирование по дням
CREATE TABLE IF NOT EXISTS web_logs_optimized_daily (
    timestamp DateTime,
    user_id UInt64,
    url LowCardinality(String),
    response_time UInt32,
    status_code UInt16
) ENGINE = MergeTree()
PARTITION BY toYYYYMMDD(timestamp)
ORDER BY (toDate(timestamp), url, user_id, timestamp)
SETTINGS index_granularity = 8192;

CREATE TABLE IF NOT EXISTS daily_stats (
    date Date,
    url LowCardinality(String),
    request_count UInt64,
    total_response_time UInt64,
    error_count UInt64
) ENGINE = SummingMergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (date, url);

-- Материализованное представление для статистики по дням
CREATE MATERIALIZED VIEW IF NOT EXISTS daily_stats_mv
TO daily_stats
AS SELECT
    toDate(timestamp) AS date,
    url,
    COUNT(*) AS request_count,
    SUM(response_time) AS total_response_time,
    sum(status_code >= 400) AS error_count
FROM web_logs
GROUP BY date, url;

-- Таблица для статистики по пользователям
CREATE TABLE IF NOT EXISTS user_stats (
    date Date,
    user_id UInt64,
    request_count UInt64,
    total_response_time UInt64,
    error_count UInt64
) ENGINE = SummingMergeTree()
PARTITION BY toYYYYMM(date)
ORDER BY (date, user_id);

-- Материализованное представление для статистики по пользователям
CREATE MATERIALIZED VIEW IF NOT EXISTS user_stats_mv
TO user_stats
AS SELECT
    toDate(timestamp) AS date,
    user_id,
    COUNT(*) AS request_count,
    SUM(response_time) AS total_response_time,
    sum(status_code >= 400) AS error_count
FROM web_logs
GROUP BY date, user_id;

-- Перенос данных в оптимизированную таблицу
INSERT INTO web_logs_optimized
SELECT * FROM web_logs;

-- Backfill для заполнения статистики по уже загруженным данным
INSERT INTO daily_stats
SELECT
    toDate(timestamp) AS date,
    url,
    count() AS request_count,
    sum(response_time) AS total_response_time,
    sum(status_code >= 400) AS error_count
FROM web_logs
GROUP BY date, url;

INSERT INTO user_stats
SELECT
    toDate(timestamp) AS date,
    user_id,
    count() AS request_count,
    sum(response_time) AS total_response_time,
    sum(status_code >= 400) AS error_count
FROM web_logs
GROUP BY date, user_id;

-- Примеры запросов к материализованным представлениям
SELECT 
    date,
    sum(request_count) AS total_requests
FROM daily_stats
GROUP BY date
ORDER BY date DESC;

SELECT 
    user_id,
    sum(request_count) AS total_requests,
    sum(error_count) AS total_errors
FROM user_stats
GROUP BY user_id
ORDER BY total_requests DESC
LIMIT 10;
