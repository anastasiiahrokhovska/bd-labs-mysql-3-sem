from flask import Flask

from .routes.api_routes import api, web


def create_app():
    app = Flask(__name__)
    app.json.sort_keys = False
    app.register_blueprint(api, url_prefix="/api")
    app.register_blueprint(web)
    return app
