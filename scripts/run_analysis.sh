#!/bin/bash
docker-compose exec -T clickhouse clickhouse-client < sql/02_analysis.sql

