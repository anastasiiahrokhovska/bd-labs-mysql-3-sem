from datetime import date, datetime
from decimal import Decimal

def serialize_value(value):
    if isinstance(value, (date, datetime)):
        return value.isoformat()
    if isinstance(value, Decimal):
        return float(value)
    if isinstance(value, bytes):
        return value.decode("utf-8")
    return value

def serialize_row(row):
    return {key: serialize_value(value) for key, value in row.items()}

def success(data, message=None, status=200):
    payload = {"data": data}
    if message:
        payload["message"] = message
    return payload, status
