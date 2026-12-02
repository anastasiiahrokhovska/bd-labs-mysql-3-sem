"""Route layer: maps URL addresses and HTTP methods to controller functions."""
from flask import Blueprint

from app.controllers import api_controller as c
from app.controllers import web_controller

web = Blueprint("web", __name__)
web.add_url_rule("/", view_func=web_controller.index, methods=["GET"])

api = Blueprint("api", __name__)
api.add_url_rule("/health", view_func=c.health, methods=["GET"])

# M:1 — owners and their properties
api.add_url_rule("/owners/properties", view_func=c.owners_with_properties, methods=["GET"])
api.add_url_rule("/owners/<int:owner_id>/properties", view_func=c.properties_by_owner, methods=["GET"])
api.add_url_rule("/cities/<string:city_name>/properties", view_func=c.properties_by_city, methods=["GET"])

# M:M — properties and amenities through the junction table property_amenities
api.add_url_rule("/properties/amenities", view_func=c.properties_with_amenities, methods=["GET"])
api.add_url_rule("/properties/<int:property_id>/amenities", view_func=c.property_amenities, methods=["GET"])
api.add_url_rule("/properties/<int:property_id>/amenities/<int:amenity_id>",
                 view_func=c.add_property_amenity, methods=["POST"])
api.add_url_rule("/properties/<int:property_id>/amenities/<int:amenity_id>",
                 view_func=c.delete_property_amenity, methods=["DELETE"])

# Stored procedures of laboratory work 5
api.add_url_rule("/procedures/insert-user", view_func=c.procedure_insert_user, methods=["POST"])
api.add_url_rule("/procedures/add-amenity-to-property",
                 view_func=c.procedure_add_amenity_to_property, methods=["POST"])
api.add_url_rule("/procedures/insert-noname-amenities",
                 view_func=c.procedure_insert_noname_amenities, methods=["POST"])
api.add_url_rule("/procedures/price-stats", view_func=c.procedure_price_stats, methods=["GET"])
api.add_url_rule("/procedures/split-cities", view_func=c.procedure_split_cities, methods=["POST"])

# CRUD for every table listed in RESOURCE_CONFIG
api.add_url_rule("/<resource>", view_func=c.list_resource, methods=["GET"])
api.add_url_rule("/<resource>", view_func=c.create_resource, methods=["POST"])
api.add_url_rule("/<resource>/<int:record_id>", view_func=c.get_resource, methods=["GET"])
api.add_url_rule("/<resource>/<int:record_id>", view_func=c.update_resource, methods=["PUT"])
api.add_url_rule("/<resource>/<int:record_id>", view_func=c.delete_resource, methods=["DELETE"])
