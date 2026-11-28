from dao.base_dao import BaseDAO
from dao.rental_dao import RentalDAO
from services.errors import ValidationError

class RentalService:
    def __init__(self):
        self.dao = BaseDAO()
        self.rental_dao = RentalDAO()

    def list_records(self, table, limit=100, offset=0):
        if not 1 <= limit <= 500 or offset < 0:
            raise ValidationError("limit must be 1..500 and offset must be >= 0")
        return self.dao.list(table, limit, offset)

    def get_record(self, table, key_values):
        return self.dao.get(table, key_values)

    def create_record(self, table, data):
        return self.dao.create(table, data)

    def update_record(self, table, key_values, data):
        return self.dao.update(table, key_values, data)

    def delete_record(self, table, key_values):
        return self.dao.delete(table, key_values)

    def properties_with_owners(self):
        return self.rental_dao.properties_with_owners()

    def properties_for_owner(self, owner_id):
        return self.rental_dao.properties_for_owner(owner_id)

    def amenities_for_property(self, property_id):
        return self.rental_dao.amenities_for_property(property_id)

    def properties_with_amenities(self):
        return self.rental_dao.properties_with_amenities()
