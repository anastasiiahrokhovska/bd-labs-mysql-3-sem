from app.dao.property_dao import PropertyDAO
from app.dto.dto import to_dto_list


class PropertyService:
    def __init__(self):
        self.dao = PropertyDAO()

    def by_city(self, city):
        return to_dto_list(self.dao.find_properties_by_city(city))

    def by_owner(self, owner_id):
        return to_dto_list(self.dao.find_properties_by_owner(owner_id))

    def amenities(self, property_id):
        return to_dto_list(self.dao.find_amenities(property_id))

    def add_amenity(self, property_id, amenity_id):
        return self.dao.attach_amenity(property_id, amenity_id)

    def remove_amenity(self, property_id, amenity_id):
        return self.dao.detach_amenity(property_id, amenity_id)
