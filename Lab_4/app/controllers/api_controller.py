from flask import Blueprint, jsonify, request
from mysql.connector import IntegrityError, Error

from app.services.generic_service import GenericService
from app.services.property_service import PropertyService

api = Blueprint("api", __name__)
property_service = PropertyService()


def error_response(message, status):
    return jsonify({"success": False, "error": message}), status


@api.get("/health")
def health():
    return jsonify({"success": True, "message": "Rental Platform API is running"})


@api.get("/<resource>")
def list_resource(resource):
    try:
        return jsonify({"success": True, "data": GenericService(resource).list_all()})
    except KeyError:
        return error_response("Unknown resource.", 404)
    except Error:
        return error_response("Database connection or query failed.", 500)


@api.get("/<resource>/<int:record_id>")
def get_resource(resource, record_id):
    try:
        item = GenericService(resource).get(record_id)
        if item is None:
            return error_response("Record not found.", 404)
        return jsonify({"success": True, "data": item})
    except KeyError:
        return error_response("Unknown resource.", 404)
    except Error:
        return error_response("Database connection or query failed.", 500)


@api.post("/<resource>")
def create_resource(resource):
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return error_response("Request body must be a JSON object.", 400)
    try:
        service = GenericService(resource)
        new_id = service.create(data)
        return jsonify({"success": True, "id": new_id, "data": service.get(new_id)}), 201
    except KeyError:
        return error_response("Unknown resource.", 404)
    except ValueError as exc:
        return error_response(str(exc), 400)
    except IntegrityError as exc:
        return error_response(str(exc), 409)
    except Error:
        return error_response("Database connection or query failed.", 500)


@api.put("/<resource>/<int:record_id>")
def update_resource(resource, record_id):
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return error_response("Request body must be a JSON object.", 400)
    try:
        service = GenericService(resource)
        if service.get(record_id) is None:
            return error_response("Record not found.", 404)
        service.update(record_id, data)
        return jsonify({"success": True, "data": service.get(record_id)})
    except KeyError:
        return error_response("Unknown resource.", 404)
    except ValueError as exc:
        return error_response(str(exc), 400)
    except IntegrityError as exc:
        return error_response(str(exc), 409)
    except Error:
        return error_response("Database connection or query failed.", 500)


@api.delete("/<resource>/<int:record_id>")
def delete_resource(resource, record_id):
    try:
        service = GenericService(resource)
        if service.get(record_id) is None:
            return error_response("Record not found.", 404)
        service.delete(record_id)
        return jsonify({"success": True, "message": "Record deleted."})
    except KeyError:
        return error_response("Unknown resource.", 404)
    except IntegrityError as exc:
        return error_response(str(exc), 409)
    except Error:
        return error_response("Database connection or query failed.", 500)


# M:1: each property belongs to one owner; one owner may have many properties.
@api.get("/owners/<int:owner_id>/properties")
def properties_by_owner(owner_id):
    try:
        return jsonify({"success": True, "data": property_service.by_owner(owner_id)})
    except Error:
        return error_response("Database connection or query failed.", 500)


# Additional grouped query: list all properties located in a city.
@api.get("/cities/<path:city>/properties")
def properties_by_city(city):
    try:
        return jsonify({"success": True, "data": property_service.by_city(city)})
    except Error:
        return error_response("Database connection or query failed.", 500)


# M:M: properties and amenities are connected through property_amenities.
@api.get("/properties/<int:property_id>/amenities")
def property_amenities(property_id):
    try:
        return jsonify({"success": True, "data": property_service.amenities(property_id)})
    except Error:
        return error_response("Database connection or query failed.", 500)


@api.post("/properties/<int:property_id>/amenities/<int:amenity_id>")
def add_property_amenity(property_id, amenity_id):
    try:
        property_service.add_amenity(property_id, amenity_id)
        return jsonify({"success": True, "message": "Amenity attached to property."}), 201
    except IntegrityError as exc:
        return error_response(str(exc), 409)
    except Error:
        return error_response("Database connection or query failed.", 500)


@api.delete("/properties/<int:property_id>/amenities/<int:amenity_id>")
def delete_property_amenity(property_id, amenity_id):
    try:
        deleted = property_service.remove_amenity(property_id, amenity_id)
        if not deleted:
            return error_response("Relationship not found.", 404)
        return jsonify({"success": True, "message": "Amenity detached from property."})
    except Error:
        return error_response("Database connection or query failed.", 500)
