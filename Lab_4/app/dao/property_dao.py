from app.db import get_cursor


class PropertyDAO:
    """DAO methods for relationship queries."""

    def find_properties_by_city(self, city):
        sql = """
            SELECT p.*, u.full_name AS owner_name, u.email AS owner_email,
                   pt.type_name AS property_type
            FROM properties p
            JOIN users u ON u.user_id = p.owner_id
            JOIN property_types pt ON pt.property_type_id = p.property_type_id
            WHERE p.city = %s
            ORDER BY p.property_id
        """
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (city,))
            return cursor.fetchall()

    def find_properties_by_owner(self, owner_id):
        sql = """
            SELECT p.*, u.full_name AS owner_name, pt.type_name AS property_type
            FROM properties p
            JOIN users u ON u.user_id = p.owner_id
            JOIN property_types pt ON pt.property_type_id = p.property_type_id
            WHERE p.owner_id = %s
            ORDER BY p.property_id
        """
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (owner_id,))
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
        sql = """
            DELETE FROM property_amenities
            WHERE property_id = %s AND amenity_id = %s
        """
        with get_cursor() as (_, cursor):
            cursor.execute(sql, (property_id, amenity_id))
            return cursor.rowcount
