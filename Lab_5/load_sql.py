"""Runs Lab_5.sql without MySQL Workbench: python load_sql.py

Understands the DELIMITER command, so triggers and procedures are created correctly.
Connection settings are taken from the .env file (the same as for the Flask app).
"""
import sys
from pathlib import Path

from app.db import connect


def split_statements(text):
    delimiter, buffer = ";", []
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.upper().startswith("DELIMITER "):
            delimiter = stripped.split()[1]
            continue
        if not stripped or stripped.startswith("--"):
            continue
        buffer.append(line)
        if stripped.endswith(delimiter):
            statement = "\n".join(buffer).rstrip()[: -len(delimiter)].strip()
            buffer = []
            if statement:
                yield statement


def main():
    path = Path(sys.argv[1] if len(sys.argv) > 1 else "Lab_5.sql")
    connection = connect()
    cursor = connection.cursor()
    count = 0
    for statement in split_statements(path.read_text(encoding="utf-8")):
        cursor.execute(statement)
        if cursor.with_rows:
            cursor.fetchall()
        count += 1
    connection.commit()
    cursor.close()
    connection.close()
    print(f"OK: {count} statements from {path.name} executed")


if __name__ == "__main__":
    main()
