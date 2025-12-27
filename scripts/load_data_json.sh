#!/bin/bash
docker-compose exec -T clickhouse clickhouse-client --query="INSERT INTO web_logs FORMAT JSONEachRow" < data/logs.jsonl
docker-compose exec -T clickhouse clickhouse-client --query="SELECT COUNT(*) as total_records FROM web_logs"

