from flask import Blueprint, jsonify, request
from services.rental_service import RentalService

api = Blueprint("api", __name__)
service = RentalService()

@api.get("/tables")
def tables():
    from dao.base_dao import TABLES
    return jsonify({"data": sorted(TABLES)})

@api.route("/<table>", methods=["GET", "POST"])
def collection(table):
    if request.method == "GET":
        limit = request.args.get("limit", default=100, type=int)
        offset = request.args.get("offset", default=0, type=int)
        return jsonify({"data": service.list_records(table, limit, offset)})
    result = service.create_record(table, request.get_json(silent=True))
    return jsonify({"data": result, "message": "Record created"}), 201

@api.route("/<table>/<path:key>", methods=["GET", "PUT", "DELETE"])
def item(table, key):
    key_values = key.split(",")
    if request.method == "GET":
        return jsonify({"data": service.get_record(table, key_values)})
    if request.method == "PUT":
        result = service.update_record(table, key_values, request.get_json(silent=True))
        return jsonify({"data": result, "message": "Record updated"})
    result = service.delete_record(table, key_values)
    return jsonify({"data": result, "message": "Record deleted"})
