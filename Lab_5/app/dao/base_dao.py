from app.db import get_cursor


class BaseDAO:
    """Generic DAO: the same four operations for any table.

    Table and column names come only from RESOURCE_CONFIG on the server;
    values from the client are always passed as %s parameters.
    """

    def __init__(self, table, primary_key, columns):
        self.table = table
        self.primary_key = primary_key
        self.columns = tuple(columns)

    def find_all(self):
        sql = f"SELECT * FROM `{self.table}` ORDER BY `{self.primary_key}`"
        with get_cursor() as (_, cursor):
            cursor.execute(sql)
            return cursor.fetchall()

    def find_by_id(self, record_id):
        sql = f"SELECT * FROM `{self.table}` WHERE `{self.primary_key}` = %s"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (record_id,))
            return cursor.fetchone()

    def insert(self, data):
        fields = [key for key in data if key in self.columns]
        names = ", ".join(f"`{field}`" for field in fields)
        placeholders = ", ".join(["%s"] * len(fields))
        values = tuple(data[field] for field in fields)
        sql = f"INSERT INTO `{self.table}` ({names}) VALUES ({placeholders})"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, values)
            return cursor.lastrowid

    def update(self, record_id, data):
        fields = [key for key in data if key in self.columns]
        assignments = ", ".join(f"`{field}` = %s" for field in fields)
        values = tuple(data[field] for field in fields) + (record_id,)
        sql = f"UPDATE `{self.table}` SET {assignments} WHERE `{self.primary_key}` = %s"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, values)
            return cursor.rowcount

    def delete(self, record_id):
        sql = f"DELETE FROM `{self.table}` WHERE `{self.primary_key}` = %s"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (record_id,))
            return cursor.rowcount
