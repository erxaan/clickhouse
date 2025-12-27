#!/bin/bash
tail -n +2 data/logs.csv | docker-compose exec -T clickhouse clickhouse-client --query="INSERT INTO web_logs FORMAT CSV"
docker-compose exec -T clickhouse clickhouse-client --query="SELECT COUNT(*) as total_records FROM web_logs"

