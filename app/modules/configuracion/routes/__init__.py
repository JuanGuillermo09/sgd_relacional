from app.modules.configuracion.routes.categorias import bp as categorias_bp
from app.modules.configuracion.routes.ciudades import bp as ciudades_bp
from app.modules.configuracion.routes.departamentos import bp as departamentos_bp
from app.modules.configuracion.routes.lista_valores import bp as lista_valores_bp
from app.modules.configuracion.routes.modulos import bp as modulos_bp
from app.modules.configuracion.routes.paises import bp as paises_bp
from app.modules.configuracion.routes.rol import bp as roles_bp
from app.modules.configuracion.routes.usuarios import bp as usuarios_bp


def register_blueprints(configuracion_bp):
    """Registra las rutas del módulo de configuración bajo un único módulo."""
    configuracion_bp.register_blueprint(paises_bp, url_prefix="/paises")
    configuracion_bp.register_blueprint(departamentos_bp, url_prefix="/departamentos")
    configuracion_bp.register_blueprint(ciudades_bp, url_prefix="/ciudades")
    configuracion_bp.register_blueprint(usuarios_bp, url_prefix="/usuarios")
    configuracion_bp.register_blueprint(roles_bp, url_prefix="/roles")
    configuracion_bp.register_blueprint(categorias_bp, url_prefix="/categorias")
    configuracion_bp.register_blueprint(lista_valores_bp, url_prefix="/lista_valores")
    configuracion_bp.register_blueprint(modulos_bp, url_prefix="/modulos")
