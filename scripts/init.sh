#!/bin/bash
clickhouse-client --host clickhouse < /sql/01_init.sql
tail -n +2 /data/logs.csv | clickhouse-client --host clickhouse --query='INSERT INTO web_logs FORMAT CSV'
clickhouse-client --host clickhouse --query='SELECT COUNT(*) as total_records FROM web_logs'

