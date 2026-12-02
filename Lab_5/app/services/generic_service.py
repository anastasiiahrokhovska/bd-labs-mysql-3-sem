from app.dao.base_dao import BaseDAO
from app.dto.dto import to_dto, to_dto_list

# Resource name in the URL -> (table, primary key, columns a client may send).
# Table and column names are taken only from this dictionary, never from the request.
RESOURCE_CONFIG = {
    "users": ("users", "user_id", ["full_name", "email", "phone", "role"]),
    "cities": ("cities", "city_id", ["city_name", "country"]),
    "property-types": ("property_types", "property_type_id", ["type_name", "description"]),
    "amenities": ("amenities", "amenity_id", ["amenity_name"]),
    "accounts": ("accounts", "account_id", ["user_id", "account_name", "account_type", "currency", "balance"]),
    "properties": ("properties", "property_id", [
        "owner_id", "property_type_id", "city_id", "title", "description", "address_line", "bedrooms",
        "bathrooms", "max_guests", "area_sqm", "price_per_night", "currency", "is_active"]),
    "property-photos": ("property_photos", "photo_id", ["property_id", "photo_url", "caption", "is_cover"]),
    "property-availability": ("property_availability", "availability_id", [
        "property_id", "available_from", "available_to", "is_available"]),
    "bookings": ("bookings", "booking_id", [
        "property_id", "tenant_id", "check_in", "check_out", "guests_count", "total_amount", "currency",
        "status", "decided_at"]),
    "maintenance-requests": ("maintenance_requests", "request_id", [
        "property_id", "title", "description", "status"]),
    "reviews": ("reviews", "review_id", ["booking_id", "rating", "review_text"]),
    "payments": ("payments", "payment_id", [
        "booking_id", "payer_account_id", "service_account_id", "amount", "currency", "status", "paid_at"]),
    "payouts": ("payouts", "payout_id", [
        "booking_id", "service_account_id", "owner_account_id", "gross_amount", "service_fee", "net_amount",
        "currency", "status", "paid_at"]),
    "transactions": ("transactions", "transaction_id", [
        "from_account_id", "to_account_id", "payment_id", "payout_id", "amount", "currency",
        "transaction_type", "status", "description"]),
}


class GenericService:
    """CRUD logic that is the same for every table of the database."""

    def __init__(self, resource):
        if resource not in RESOURCE_CONFIG:
            raise LookupError("Unknown resource.")
        table, primary_key, columns = RESOURCE_CONFIG[resource]
        self.columns = columns
        self.dao = BaseDAO(table, primary_key, columns)

    def list_all(self):
        return to_dto_list(self.dao.find_all())

    def get(self, record_id):
        row = self.dao.find_by_id(record_id)
        if row is None:
            raise LookupError("Record not found.")
        return to_dto(row)

    def create(self, data):
        self._validate(data)
        return self.dao.insert(data)

    def update(self, record_id, data):
        self._validate(data)
        self.get(record_id)
        self.dao.update(record_id, data)
        return self.get(record_id)

    def delete(self, record_id):
        self.get(record_id)
        self.dao.delete(record_id)

    def _validate(self, data):
        unknown = sorted(set(data) - set(self.columns))
        if unknown:
            raise ValueError("Unknown fields: " + ", ".join(unknown))
        if not data:
            raise ValueError("At least one field is required.")
