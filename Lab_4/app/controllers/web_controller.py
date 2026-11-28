from flask import Blueprint, jsonify

web = Blueprint("web", __name__)


@web.get("/")
def index():
    return jsonify({
        "project": "Rental Platform Back-End",
        "technology": "Flask + Python + MySQL",
        "api": "/api",
        "health": "/api/health",
    })
