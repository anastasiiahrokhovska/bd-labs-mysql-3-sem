from config.database import get_connection
from services.errors import NotFoundError, ValidationError, DatabaseError
from dto.serializers import serialize_row

TABLES = {
    "users", "property_types", "amenities", "accounts", "properties",
    "property_amenities", "property_photos", "bookings", "reviews",
    "payments", "payouts", "transactions", "property_availability"
}

class BaseDAO:
    def _validate_table(self, table):
        if table not in TABLES:
            raise ValidationError(f"Unsupported table: {table}")

    def _query(self, sql, params=(), fetch=None, commit=False):
        connection = None
        cursor = None
        try:
            connection = get_connection()
            cursor = connection.cursor(dictionary=True)
            cursor.execute(sql, params)
            result = None
            if fetch == "one":
                result = cursor.fetchone()
            elif fetch == "all":
                result = cursor.fetchall()
            if commit:
                connection.commit()
                result = {"affected_rows": cursor.rowcount, "last_id": cursor.lastrowid}
            return result
        except ValidationError:
            raise
        except Exception as exc:
            if connection:
                connection.rollback()
            raise DatabaseError(str(exc)) from exc
        finally:
            if cursor:
                cursor.close()
            if connection and connection.is_connected():
                connection.close()

    def columns(self, table):
        self._validate_table(table)
        rows = self._query(f"SHOW COLUMNS FROM `{table}`", fetch="all")
        return {row["Field"] for row in rows}

    def primary_keys(self, table):
        self._validate_table(table)
        rows = self._query(f"SHOW KEYS FROM `{table}` WHERE Key_name = 'PRIMARY'", fetch="all")
        return [row["Column_name"] for row in sorted(rows, key=lambda item: item["Seq_in_index"])]

    def list(self, table, limit=100, offset=0):
        self._validate_table(table)
        rows = self._query(f"SELECT * FROM `{table}` LIMIT %s OFFSET %s", (limit, offset), "all")
        return [serialize_row(row) for row in rows]

    def get(self, table, key_values):
        keys = self.primary_keys(table)
        if len(keys) != len(key_values):
            raise ValidationError(f"Table {table} requires {len(keys)} primary-key value(s)")
        where = " AND ".join(f"`{key}` = %s" for key in keys)
        row = self._query(f"SELECT * FROM `{table}` WHERE {where}", tuple(key_values), "one")
        if not row:
            raise NotFoundError(f"Record not found in {table}")
        return serialize_row(row)

    def create(self, table, data):
        self._validate_table(table)
        if not isinstance(data, dict) or not data:
            raise ValidationError("Request body must be a non-empty JSON object")
        allowed = self.columns(table)
        unknown = set(data) - allowed
        if unknown:
            raise ValidationError("Unknown field(s): " + ", ".join(sorted(unknown)))
        fields = list(data.keys())
        names = ", ".join(f"`{field}`" for field in fields)
        placeholders = ", ".join(["%s"] * len(fields))
        result = self._query(
            f"INSERT INTO `{table}` ({names}) VALUES ({placeholders})",
            tuple(data[field] for field in fields), commit=True
        )
        keys = self.primary_keys(table)
        if len(keys) == 1:
            key = data.get(keys[0], result["last_id"])
            if key:
                return self.get(table, [key])
        return {"affected_rows": result["affected_rows"], "primary_key": keys}

    def update(self, table, key_values, data):
        self._validate_table(table)
        if not isinstance(data, dict) or not data:
            raise ValidationError("Request body must be a non-empty JSON object")
        keys = self.primary_keys(table)
        if len(keys) != len(key_values):
            raise ValidationError(f"Table {table} requires {len(keys)} primary-key value(s)")
        allowed = self.columns(table)
        unknown = set(data) - allowed
        if unknown:
            raise ValidationError("Unknown field(s): " + ", ".join(sorted(unknown)))
        if set(data).intersection(keys):
            raise ValidationError("Primary-key fields cannot be changed")
        assignments = ", ".join(f"`{field}` = %s" for field in data)
        where = " AND ".join(f"`{key}` = %s" for key in keys)
        result = self._query(
            f"UPDATE `{table}` SET {assignments} WHERE {where}",
            tuple(data.values()) + tuple(key_values), commit=True
        )
        if result["affected_rows"] == 0:
            # Distinguish unchanged values from a missing row.
            self.get(table, key_values)
        return self.get(table, key_values)

    def delete(self, table, key_values):
        self._validate_table(table)
        keys = self.primary_keys(table)
        if len(keys) != len(key_values):
            raise ValidationError(f"Table {table} requires {len(keys)} primary-key value(s)")
        where = " AND ".join(f"`{key}` = %s" for key in keys)
        result = self._query(
            f"DELETE FROM `{table}` WHERE {where}", tuple(key_values), commit=True
        )
        if result["affected_rows"] == 0:
            raise NotFoundError(f"Record not found in {table}")
        return {"deleted": True, "table": table}
