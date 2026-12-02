from app.dao.procedure_dao import ProcedureDAO
from app.dto.dto import to_dto, to_dto_list


class ProcedureService:
    """Business logic for the stored procedures of laboratory work 5."""

    def __init__(self):
        self.dao = ProcedureDAO()

    @staticmethod
    def _require(data, fields):
        missing = [field for field in fields if not str(data.get(field) or "").strip()]
        if missing:
            raise ValueError("Required fields: " + ", ".join(missing))

    # 2a - parameterised insert
    def insert_user(self, data):
        self._require(data, ["full_name", "email"])
        rows = self.dao.insert_user(
            data["full_name"], data["email"], data.get("phone"), data.get("role", "tenant"))
        return to_dto(rows[0])

    # 2b - M:M link by real values (property title and amenity name)
    def add_amenity_to_property(self, data):
        self._require(data, ["property_title", "amenity_name"])
        rows = self.dao.add_amenity_to_property(data["property_title"], data["amenity_name"])
        return {
            "property_id": rows[0]["property_id"],
            "title": rows[0]["title"],
            "amenities": [
                {"amenity_id": row["amenity_id"], "amenity_name": row["amenity_name"]} for row in rows
            ],
        }

    # 2c - package of 10 rows Noname+number
    def insert_noname_amenities(self):
        rows = self.dao.insert_noname_amenities()
        return sorted(to_dto_list(rows), key=lambda row: row["amenity_id"])

    # 2d - procedure that calls the user-defined function in SELECT
    def price_stats(self):
        return to_dto(self.dao.price_stats()[0])

    # 2e - procedure with a cursor
    def split_cities_randomly(self):
        return to_dto_list(self.dao.split_cities_randomly())
