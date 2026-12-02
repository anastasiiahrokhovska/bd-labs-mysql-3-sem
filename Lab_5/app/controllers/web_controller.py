from flask import jsonify


def index():
    return jsonify({
        "project": "Rental Platform Back-End",
        "technology": "Flask + Python + MySQL",
        "api": "/api",
        "health": "/api/health",
        "procedures": "/api/procedures",
    })
