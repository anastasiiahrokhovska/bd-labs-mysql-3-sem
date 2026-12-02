from app.db import get_cursor

PROPERTY_SELECT = """
    SELECT p.property_id, p.title, pt.type_name AS property_type,
           c.city_name AS city, c.country, p.address_line,
           p.bedrooms, p.bathrooms, p.max_guests, p.area_sqm,
           p.price_per_night, p.currency, p.is_active,
           u.user_id AS owner_id, u.full_name AS owner_name
    FROM properties p
    JOIN users u ON u.user_id = p.owner_id
    JOIN property_types pt ON pt.property_type_id = p.property_type_id
    JOIN cities c ON c.city_id = p.city_id
"""


class PropertyDAO:
    """SQL queries that use relationships between tables."""

    # ---- M:1 ----
    def find_owners_with_properties(self):
        sql = """
            SELECT u.user_id AS owner_id, u.full_name, u.email,
                   p.property_id, p.title, pt.type_name AS property_type,
                   c.city_name AS city, p.price_per_night, p.is_active
            FROM users u
            JOIN properties p ON p.owner_id = u.user_id
            JOIN property_types pt ON pt.property_type_id = p.property_type_id
            JOIN cities c ON c.city_id = p.city_id
            ORDER BY u.user_id, p.property_id
        """
        with get_cursor() as (_, cursor):
            cursor.execute(sql)
            return cursor.fetchall()

    def find_properties_by_owner(self, owner_id):
        sql = PROPERTY_SELECT + " WHERE p.owner_id = %s ORDER BY p.property_id"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (owner_id,))
            return cursor.fetchall()

    def find_properties_by_city(self, city_name):
        sql = PROPERTY_SELECT + " WHERE c.city_name = %s ORDER BY p.property_id"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (city_name,))
            return cursor.fetchall()

    # ---- M:M ----
    def find_properties_with_amenities(self):
        sql = """
            SELECT p.property_id, p.title, a.amenity_id, a.amenity_name
            FROM properties p
            LEFT JOIN property_amenities pa ON pa.property_id = p.property_id
            LEFT JOIN amenities a ON a.amenity_id = pa.amenity_id
            ORDER BY p.property_id, a.amenity_id
        """
        with get_cursor() as (_, cursor):
            cursor.execute(sql)
            return cursor.fetchall()

    def find_amenities(self, property_id):
        sql = """
            SELECT a.amenity_id, a.amenity_name
            FROM property_amenities pa
            JOIN amenities a ON a.amenity_id = pa.amenity_id
            WHERE pa.property_id = %s
            ORDER BY a.amenity_id
        """
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (property_id,))
            return cursor.fetchall()

    def attach_amenity(self, property_id, amenity_id):
        sql = "INSERT INTO property_amenities (property_id, amenity_id) VALUES (%s, %s)"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (property_id, amenity_id))
            return cursor.rowcount

    def detach_amenity(self, property_id, amenity_id):
        sql = "DELETE FROM property_amenities WHERE property_id = %s AND amenity_id = %s"
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (property_id, amenity_id))
            return cursor.rowcount
