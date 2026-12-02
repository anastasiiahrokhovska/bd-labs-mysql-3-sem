"""Controllers: read the HTTP request, call a service, build the JSON response."""
from functools import wraps

from flask import jsonify, request
from mysql.connector import Error, IntegrityError

from app.services.generic_service import GenericService
from app.services.procedure_service import ProcedureService
from app.services.property_service import PropertyService

property_service = PropertyService()
procedure_service = ProcedureService()

# MySQL error codes caused by wrong data in the request body -> 400 Bad Request:
# 1048 column cannot be NULL, 1364 required field is missing, 1265/1366 wrong value
# (for example an unknown ENUM option), 1264 number out of range, 1292 wrong date,
# 1406 text is too long, 3819 CHECK constraint is violated,
# 1644 SIGNAL raised by a trigger or a stored procedure (laboratory work 5).
BAD_REQUEST_ERRORS = {1048, 1264, 1265, 1292, 1364, 1366, 1406, 1644, 3819}


def success(data=None, status=200, **extra):
    body = {"success": True, **extra}
    if data is not None:
        body["data"] = data
    return jsonify(body), status


def error_response(message, status):
    return jsonify({"success": False, "error": message}), status


def handle_errors(view):
    """Turns service and database exceptions into HTTP statuses."""
    @wraps(view)
    def wrapper(*args, **kwargs):
        try:
            return view(*args, **kwargs)
        except LookupError as exc:
            return error_response(str(exc), 404)
        except ValueError as exc:
            return error_response(str(exc), 400)
        except Error as exc:
            if exc.errno in BAD_REQUEST_ERRORS:
                return error_response(exc.msg, 400)
            if isinstance(exc, IntegrityError):
                # duplicate value or a foreign key conflict
                return error_response(exc.msg, 409)
            return error_response("Database connection or query failed.", 500)
    return wrapper


def json_body():
    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        raise ValueError("Request body must be a JSON object.")
    return data


def health():
    return success(message="Rental Platform API is running")


# ------------------------------- CRUD -------------------------------------
@handle_errors
def list_resource(resource):
    return success(GenericService(resource).list_all())


@handle_errors
def get_resource(resource, record_id):
    return success(GenericService(resource).get(record_id))


@handle_errors
def create_resource(resource):
    service = GenericService(resource)
    new_id = service.create(json_body())
    return success(service.get(new_id), 201, id=new_id)


@handle_errors
def update_resource(resource, record_id):
    return success(GenericService(resource).update(record_id, json_body()))


@handle_errors
def delete_resource(resource, record_id):
    GenericService(resource).delete(record_id)
    return success(message="Record deleted.")


# ------------------------------- M:1 --------------------------------------
# Each property belongs to one owner; one owner may have many properties.
@handle_errors
def owners_with_properties():
    return success(property_service.owners_with_properties())


@handle_errors
def properties_by_owner(owner_id):
    return success(property_service.by_owner(owner_id))


@handle_errors
def properties_by_city(city_name):
    return success(property_service.by_city(city_name))


# ------------------------------- M:M --------------------------------------
# Properties and amenities are connected through property_amenities.
@handle_errors
def properties_with_amenities():
    return success(property_service.properties_with_amenities())


@handle_errors
def property_amenities(property_id):
    return success(property_service.amenities(property_id))


@handle_errors
def add_property_amenity(property_id, amenity_id):
    property_service.add_amenity(property_id, amenity_id)
    return success(property_service.amenities(property_id), 201, message="Amenity attached to property.")


@handle_errors
def delete_property_amenity(property_id, amenity_id):
    property_service.remove_amenity(property_id, amenity_id)
    return success(message="Amenity detached from property.")


# ----------------------- Stored procedures (Lab 5) -------------------------
@handle_errors
def procedure_insert_user():
    """2a: CALL sp_insert_user(full_name, email, phone, role)."""
    return success(procedure_service.insert_user(json_body()), 201)


@handle_errors
def procedure_add_amenity_to_property():
    """2b: CALL sp_add_amenity_to_property(property_title, amenity_name)."""
    return success(procedure_service.add_amenity_to_property(json_body()), 201)


@handle_errors
def procedure_insert_noname_amenities():
    """2c: CALL sp_insert_noname_amenities()."""
    return success(procedure_service.insert_noname_amenities(), 201)


@handle_errors
def procedure_price_stats():
    """2d: CALL sp_show_price_stats() - uses the function fn_property_price_stat."""
    return success(procedure_service.price_stats())


@handle_errors
def procedure_split_cities():
    """2e: CALL sp_split_cities_randomly() - procedure with a cursor."""
    return success(procedure_service.split_cities_randomly(), 201)
