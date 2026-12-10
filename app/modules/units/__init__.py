from flask import Blueprint

bp = Blueprint(
    "units",
    __name__,
    template_folder="templates",
    static_folder="static",
)

from app.modules.units import routes
