from datetime import date, datetime
from decimal import Decimal


def serialize(value):
    """Convert MySQL/Python values into JSON-compatible values."""
    if isinstance(value, (date, datetime)):
        return value.isoformat()
    if isinstance(value, Decimal):
        return float(value)
    if isinstance(value, bytes):
        return value.decode("utf-8")
    if isinstance(value, dict):
        return {key: serialize(item) for key, item in value.items()}
    if isinstance(value, (list, tuple)):
        return [serialize(item) for item in value]
    return value


def to_dto(row):
    """Build a response DTO from a database row."""
    return serialize(dict(row)) if row else None


def to_dto_list(rows):
    return [to_dto(row) for row in rows]
