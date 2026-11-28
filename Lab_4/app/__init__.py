from flask import Flask
from .controllers.api_controller import api
from .controllers.web_controller import web


def create_app():
    app = Flask(__name__)
    app.register_blueprint(api, url_prefix="/api")
    app.register_blueprint(web)
    return app
