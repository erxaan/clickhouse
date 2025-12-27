CREATE TABLE IF NOT EXISTS web_logs (
    timestamp DateTime,
    user_id UInt64,
    url LowCardinality(String),
    response_time UInt32,
    status_code UInt16
) ENGINE = MergeTree()
PARTITION BY toYYYYMM(timestamp)
ORDER BY (toDate(timestamp), url, user_id, timestamp);

