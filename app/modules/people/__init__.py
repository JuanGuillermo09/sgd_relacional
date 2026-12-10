from flask import Blueprint

bp = Blueprint(
    "people",
    __name__,
    template_folder="templates",
    static_folder="static",
)

from app.modules.people import routes
