from flask import Flask, jsonify
from dotenv import load_dotenv
from controllers.api_controller import api
from controllers.relationship_controller import relationships
from services.errors import NotFoundError, ValidationError, DatabaseError

load_dotenv()

def create_app():
    app = Flask(__name__)
    app.register_blueprint(api, url_prefix="/api")
    app.register_blueprint(relationships, url_prefix="/api")

    @app.get("/")
    def index():
        return jsonify({
            "project": "Rental Platform REST API",
            "database": "rental_platform",
            "endpoints": "/api",
            "health": "/api/health"
        })

    @app.get("/api/health")
    def health():
        return jsonify({"status": "ok", "message": "API is running"})

    @app.errorhandler(NotFoundError)
    def not_found(error):
        return jsonify({"error": str(error)}), 404

    @app.errorhandler(ValidationError)
    def bad_request(error):
        return jsonify({"error": str(error)}), 400

    @app.errorhandler(DatabaseError)
    def database_error(error):
        return jsonify({"error": str(error)}), 500

    @app.errorhandler(404)
    def route_not_found(_error):
        return jsonify({"error": "Endpoint or record not found"}), 404

    return app

app = create_app()

if __name__ == "__main__":
    import os
    app.run(
        host=os.getenv("FLASK_HOST", "127.0.0.1"),
        port=int(os.getenv("FLASK_PORT", "5000")),
        debug=os.getenv("FLASK_DEBUG", "false").lower() == "true"
    )
