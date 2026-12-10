from flask import Blueprint

bp = Blueprint(
    "periods",
    __name__,
    template_folder="templates",
    static_folder="static",
)

from app.modules.periods import routes
