from app.db import get_cursor


class ProcedureDAO:
    """Calls stored procedures of the rental_platform database."""

    def call(self, name, params=()):
        """Runs CALL name(...) and returns the rows of its last result set."""
        placeholders = ", ".join(["%s"] * len(params))
        rows = []
        with get_cursor() as (_, cursor):
            cursor.execute(f"CALL {name}({placeholders})", tuple(params))
            while True:
                if cursor.with_rows:
                    rows = cursor.fetchall()
                if not cursor.nextset():
                    break
        return rows

    def insert_user(self, full_name, email, phone, role):
        return self.call("sp_insert_user", (full_name, email, phone, role))

    def add_amenity_to_property(self, property_title, amenity_name):
        return self.call("sp_add_amenity_to_property", (property_title, amenity_name))

    def insert_noname_amenities(self):
        return self.call("sp_insert_noname_amenities")

    def price_stats(self):
        return self.call("sp_show_price_stats")

    def split_cities_randomly(self):
        return self.call("sp_split_cities_randomly")
