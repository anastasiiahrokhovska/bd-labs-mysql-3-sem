from dao.base_dao import BaseDAO
from services.errors import ValidationError
from dto.serializers import serialize_row

class RentalDAO(BaseDAO):
    def properties_with_owners(self):
        rows = self._query(
            """SELECT p.property_id, p.title, p.city, p.price_per_night,
                      u.user_id AS owner_id, u.full_name AS owner_name, u.email AS owner_email
               FROM properties p
               JOIN users u ON u.user_id = p.owner_id
               ORDER BY p.property_id""",
            fetch="all"
        )
        return [serialize_row(row) for row in rows]

    def properties_for_owner(self, owner_id):
        rows = self._query(
            """SELECT p.*, u.full_name AS owner_name, u.email AS owner_email
               FROM properties p
               JOIN users u ON u.user_id = p.owner_id
               WHERE u.user_id = %s ORDER BY p.property_id""",
            (owner_id,), "all"
        )
        return [serialize_row(row) for row in rows]

    def amenities_for_property(self, property_id):
        rows = self._query(
            """SELECT p.property_id, p.title AS property_title,
                      a.amenity_id, a.amenity_name
               FROM property_amenities pa
               JOIN properties p ON p.property_id = pa.property_id
               JOIN amenities a ON a.amenity_id = pa.amenity_id
               WHERE p.property_id = %s ORDER BY a.amenity_id""",
            (property_id,), "all"
        )
        return [serialize_row(row) for row in rows]

    def properties_with_amenities(self):
        rows = self._query(
            """SELECT p.property_id, p.title, p.city,
                      a.amenity_id, a.amenity_name
               FROM properties p
               LEFT JOIN property_amenities pa ON pa.property_id = p.property_id
               LEFT JOIN amenities a ON a.amenity_id = pa.amenity_id
               ORDER BY p.property_id, a.amenity_id""",
            fetch="all"
        )
        grouped = {}
        for row in rows:
            item = grouped.setdefault(row["property_id"], {
                "property_id": row["property_id"],
                "title": row["title"],
                "city": row["city"],
                "amenities": []
            })
            if row["amenity_id"] is not None:
                item["amenities"].append({
                    "amenity_id": row["amenity_id"],
                    "amenity_name": row["amenity_name"]
                })
        return list(grouped.values())
