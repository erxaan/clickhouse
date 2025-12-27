-- 1. Количество запросов за каждый день
SELECT 
    toDate(timestamp) AS date,
    COUNT(*) AS total_requests
FROM web_logs
GROUP BY date
ORDER BY date DESC;

-- 2. Среднее время ответа для каждого URL
SELECT 
    url,
    COUNT(*) AS request_count,
    AVG(response_time) AS avg_response_time_ms,
    MIN(response_time) AS min_response_time_ms,
    MAX(response_time) AS max_response_time_ms,
    quantileTDigest(0.5)(response_time) AS median_response_time_ms,
    quantileTDigest(0.95)(response_time) AS p95_response_time_ms
FROM web_logs
GROUP BY url
ORDER BY avg_response_time_ms DESC;

-- 3. Количество запросов с ошибками (4xx и 5xx)
SELECT 
    CASE 
        WHEN status_code >= 400 AND status_code < 500 THEN '4xx - Client Errors'
        WHEN status_code >= 500 THEN '5xx - Server Errors'
        ELSE 'Success'
    END AS error_category,
    status_code,
    COUNT(*) AS request_count,
    ROUND(COUNT(*) * 100.0 / (SELECT count() FROM web_logs), 2) AS percentage
FROM web_logs
GROUP BY error_category, status_code
ORDER BY error_category, status_code;

SELECT 
    COUNT(*) AS total_errors,
    ROUND(COUNT(*) * 100.0 / (SELECT count() FROM web_logs), 2) AS error_percentage
FROM web_logs
WHERE status_code >= 400;

-- 4. Топ-10 пользователей по количеству запросов
SELECT 
    user_id,
    COUNT(*) AS request_count,
    AVG(response_time) AS avg_response_time_ms,
    COUNT(DISTINCT url) AS unique_urls_accessed,
    sum(status_code >= 400) AS error_count
FROM web_logs
GROUP BY user_id
ORDER BY request_count DESC
LIMIT 10;

-- 5. Распределение запросов по часам дня
SELECT 
    toHour(timestamp) AS hour,
    COUNT(*) AS request_count
FROM web_logs
GROUP BY hour
ORDER BY hour;

-- 6. Топ-10 самых популярных URL
SELECT 
    url,
    COUNT(*) AS request_count,
    ROUND(COUNT(*) * 100.0 / (SELECT count() FROM web_logs), 2) AS percentage
FROM web_logs
GROUP BY url
ORDER BY request_count DESC
LIMIT 10;

-- 7. Статистика по дням недели
SELECT 
    toDayOfWeek(timestamp) AS day_of_week,
    CASE toDayOfWeek(timestamp)
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
        WHEN 7 THEN 'Sunday'
    END AS day_name,
    COUNT(*) AS request_count,
    AVG(response_time) AS avg_response_time_ms
FROM web_logs
GROUP BY day_of_week, day_name
ORDER BY day_of_week;

-- 8. Пользователи с наибольшим количеством ошибок
SELECT 
    user_id,
    COUNT(*) AS total_requests,
    sum(status_code >= 400) AS error_count,
    ROUND(sum(status_code >= 400) * 100.0 / COUNT(*), 2) AS error_rate_percent
FROM web_logs
GROUP BY user_id
HAVING error_count > 0
ORDER BY error_count DESC
LIMIT 10;
