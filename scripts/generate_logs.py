#!/usr/bin/env python3
import csv
import json
import random
from datetime import datetime, timedelta
from typing import List, Dict

URLS = [
    "/api/users",
    "/api/products",
    "/api/orders",
    "/api/login",
    "/api/logout",
    "/api/cart",
    "/api/payment",
    "/api/search",
    "/api/profile",
    "/api/settings",
    "/api/notifications",
    "/api/reports",
    "/api/analytics",
    "/api/health",
    "/api/docs"
]

STATUS_CODES = [200, 301, 302, 400, 401, 403, 404, 500, 502, 503]
STATUS_WEIGHTS = [0.90, 0.02, 0.01, 0.02, 0.01, 0.01, 0.02, 0.005, 0.003, 0.002]

def generate_logs(num_records: int = 10000) -> List[Dict]:
    logs = []
    base_time = datetime.now() - timedelta(days=30)
    max_offset_seconds = 30 * 24 * 3600 - 1
    
    for i in range(num_records):
        offset_seconds = random.randint(0, max_offset_seconds)
        timestamp = base_time + timedelta(seconds=offset_seconds)
        user_id = random.randint(1, 1000)
        url = random.choice(URLS)
        status_code = random.choices(STATUS_CODES, weights=STATUS_WEIGHTS, k=1)[0]
        
        is_heavy_endpoint = url in ["/api/reports", "/api/analytics", "/api/search"]
        is_error = status_code >= 400
        
        if is_heavy_endpoint:
            if is_error and status_code >= 500:
                response_time = random.randint(3000, 5000)
            elif is_error:
                response_time = random.randint(100, 1000)
            else:
                response_time = random.randint(500, 3000)
        else:
            if is_error and status_code >= 500:
                response_time = random.choice([
                    random.randint(10, 100),
                    random.randint(2000, 5000)
                ])
            elif is_error:
                response_time = random.randint(10, 200)
            else:
                response_time = random.randint(10, 500)
        
        logs.append({
            "timestamp": timestamp.strftime("%Y-%m-%d %H:%M:%S"),
            "user_id": user_id,
            "url": url,
            "response_time": response_time,
            "status_code": status_code
        })
    
    return logs

def save_to_csv(logs: List[Dict], filename: str = "logs.csv"):
    with open(filename, 'w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=["timestamp", "user_id", "url", "response_time", "status_code"])
        writer.writeheader()
        writer.writerows(logs)
    print(f"Сохранено {len(logs)} записей в {filename}")

def save_to_jsonl(logs: List[Dict], filename: str = "logs.jsonl"):
    with open(filename, 'w', encoding='utf-8') as f:
        for row in logs:
            f.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(f"Сохранено {len(logs)} записей в {filename}")

if __name__ == "__main__":
    print("Генерация тестовых данных логов...")
    logs = generate_logs(10000)
    
    save_to_csv(logs, "logs.csv")
    save_to_jsonl(logs, "logs.jsonl")
    
    print(f"\nГенерация завершена!")
    print(f"  - Всего записей: {len(logs)}")
    print(f"  - Уникальных пользователей: {len(set(log['user_id'] for log in logs))}")
    print(f"  - Уникальных URL: {len(set(log['url'] for log in logs))}")

