import os
import mysql.connector
from mysql.connector import Error

def get_connection():
    try:
        return mysql.connector.connect(
            host=os.getenv("DB_HOST", "127.0.0.1"),
            port=int(os.getenv("DB_PORT", "3306")),
            user=os.getenv("DB_USER", "root"),
            password=os.getenv("DB_PASSWORD", ""),
            database=os.getenv("DB_NAME", "rental_platform"),
            charset="utf8mb4",
            use_unicode=True
        )
    except Error as exc:
        raise RuntimeError(f"MySQL connection failed: {exc}") from exc
