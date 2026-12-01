from app.dao.property_dao import PropertyDAO
from app.dto.dto import to_dto, to_dto_list
from app.services.generic_service import GenericService


class PropertyService:
    """Queries that follow relationships between tables (M:1 and M:M)."""

    def __init__(self):
        self.dao = PropertyDAO()

    # ---- M:1: users (owners) <- properties ----
    def owners_with_properties(self):
        """Every owner with the list of properties that belong to them."""
        owners = {}
        for row in self.dao.find_owners_with_properties():
            owner = owners.setdefault(row["owner_id"], {
                "owner_id": row["owner_id"],
                "full_name": row["full_name"],
                "email": row["email"],
                "properties": [],
            })
            owner["properties"].append(to_dto({
                "property_id": row["property_id"],
                "title": row["title"],
                "property_type": row["property_type"],
                "city": row["city"],
                "price_per_night": row["price_per_night"],
                "is_active": bool(row["is_active"]),
            }))
        return list(owners.values())

    def by_owner(self, owner_id):
        GenericService("users").get(owner_id)  # 404 if there is no such user
        return to_dto_list(self.dao.find_properties_by_owner(owner_id))

    def by_city(self, city_name):
        return to_dto_list(self.dao.find_properties_by_city(city_name))

    # ---- M:M: properties <-> amenities through property_amenities ----
    def properties_with_amenities(self):
        """Every property with all amenities linked to it in the junction table."""
        result = {}
        for row in self.dao.find_properties_with_amenities():
            item = result.setdefault(row["property_id"], {
                "property_id": row["property_id"],
                "title": row["title"],
                "amenities": [],
            })
            if row["amenity_id"] is not None:
                item["amenities"].append({"amenity_id": row["amenity_id"], "amenity_name": row["amenity_name"]})
        return list(result.values())

    def amenities(self, property_id):
        GenericService("properties").get(property_id)  # 404 if there is no such property
        return to_dto_list(self.dao.find_amenities(property_id))

    def add_amenity(self, property_id, amenity_id):
        GenericService("properties").get(property_id)
        GenericService("amenities").get(amenity_id)
        self.dao.attach_amenity(property_id, amenity_id)

    def remove_amenity(self, property_id, amenity_id):
        if not self.dao.detach_amenity(property_id, amenity_id):
            raise LookupError("Relationship not found.")
