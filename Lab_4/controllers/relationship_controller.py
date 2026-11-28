from flask import Blueprint, jsonify
from services.rental_service import RentalService

relationships = Blueprint("relationships", __name__)
service = RentalService()

@relationships.get("/properties/with-owners")
def properties_with_owners():
    return jsonify({"data": service.properties_with_owners()})

@relationships.get("/owners/<int:owner_id>/properties")
def properties_for_owner(owner_id):
    return jsonify({"data": service.properties_for_owner(owner_id)})

@relationships.get("/properties/<int:property_id>/amenities")
def amenities_for_property(property_id):
    return jsonify({"data": service.amenities_for_property(property_id)})

@relationships.get("/properties/with-amenities")
def properties_with_amenities():
    return jsonify({"data": service.properties_with_amenities()})
