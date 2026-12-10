from flask import Blueprint


bp = Blueprint(
    "configuracion",
    __name__,
    template_folder="template",
    static_folder="static",
    static_url_path="/configuracion/static",
)


from app.modules.configuracion.routes import register_blueprints

register_blueprints(bp)
