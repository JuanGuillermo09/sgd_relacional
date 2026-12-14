"""Reglas de negocio para el registro y mantenimiento de personas."""
import uuid
from datetime import datetime

from . import repositories
from .models import HcmPersonas


class PersonaNoEncontrada(Exception):
    """No existe una persona con el identificador solicitado."""


def listar_personas_paginado(requested_page, records_per_page, search_text=""):
    return repositories.listar_paginado(
        requested_page=requested_page,
        records_per_page=records_per_page,
        search_text=search_text,
    )


def obtener_persona(persona_id):
    persona = repositories.get_by_id(persona_id)
    if persona is None:
        raise PersonaNoEncontrada()
    return persona


def etiqueta_ciudad(ciudad):
    """Construye la etiqueta completa usada por los selectores de ciudad."""
    texto = (
        f"{ciudad.departamento.pais.nombre}, "
        f"{ciudad.departamento.nombre}, {ciudad.nombre}"
    )
    if not ciudad.activo:
        texto += " — inactiva"
    return texto


def obtener_ciudad(ciudad_id):
    """Recupera una ciudad con sus relaciones para mostrarla en el selector."""
    return repositories.get_ciudad(ciudad_id)


def buscar_ciudades(search_text="", limit=20):
    """Busca ciudades activas para el selector con búsqueda AJAX."""
    return repositories.buscar_ciudades(search_text, limit)


def opciones_formulario(persona=None):
    """Prepara opciones activas y conserva las relaciones actuales al editar."""
    ciudad_actual = (
        repositories.get_ciudad(persona.l_nacimiento)
        if persona and persona.l_nacimiento
        else None
    )
    ciudades = (
        [(str(ciudad_actual.id_ciudad), etiqueta_ciudad(ciudad_actual))]
        if ciudad_actual
        else []
    )
    generos = repositories.listar_valores_catalogo(
        "GENERO",
        persona.genero if persona else None,
    )
    grupos_sanguineos = repositories.listar_valores_catalogo(
        "GS_RH",
        persona.gs_rh if persona else None,
    )
    estados_civiles = repositories.listar_valores_catalogo(
        "ESTADO_CIVIL",
        persona.estado_civil if persona else None,
    )

    return {
        "ciudades": ciudades,
        "generos": _catalogo_choices(generos),
        "grupos_sanguineos": _catalogo_choices(grupos_sanguineos),
        "estados_civiles": _catalogo_choices(estados_civiles),
    }


def _catalogo_choices(valores):
    return [
        (
            str(valor.id_valor),
            valor.nombre if valor.activo else f"{valor.nombre} (inactivo)",
        )
        for valor in valores
    ]


def _normalizar_texto(valor):
    if valor is None:
        return None
    valor = valor.strip()
    return valor or None


def _preparar_datos(
    p_nombre,
    s_nombre,
    p_apellido,
    s_apellido,
    f_nacimiento,
    l_nacimiento,
    genero,
    gs_rh,
    estado_civil,
):
    nombres = (
        _normalizar_texto(p_nombre),
        _normalizar_texto(s_nombre),
        _normalizar_texto(p_apellido),
        _normalizar_texto(s_apellido),
    )
    return {
        "p_nombre": nombres[0],
        "s_nombre": nombres[1],
        "p_apellido": nombres[2],
        "s_apellido": nombres[3],
        "nombre": " ".join(nombre for nombre in nombres if nombre),
        "f_nacimiento": f_nacimiento,
        "l_nacimiento": l_nacimiento,
        "genero": genero,
        "gs_rh": gs_rh,
        "estado_civil": estado_civil,
    }


def _guardar():
    try:
        repositories.commit()
    except Exception:
        repositories.rollback()
        raise


def crear_persona(
    p_nombre,
    s_nombre,
    p_apellido,
    s_apellido,
    f_nacimiento,
    l_nacimiento,
    genero,
    gs_rh,
    estado_civil,
    activo,
    usuario_id,
):
    usuario = uuid.UUID(str(usuario_id))
    persona = HcmPersonas(
        **_preparar_datos(
            p_nombre,
            s_nombre,
            p_apellido,
            s_apellido,
            f_nacimiento,
            l_nacimiento,
            genero,
            gs_rh,
            estado_civil,
        ),
        activo=activo,
        created_user=usuario,
        updated_user=usuario,
    )
    repositories.agregar(persona)
    _guardar()
    return persona


def editar_persona(
    persona_id,
    p_nombre,
    s_nombre,
    p_apellido,
    s_apellido,
    f_nacimiento,
    l_nacimiento,
    genero,
    gs_rh,
    estado_civil,
    activo,
    usuario_id,
):
    persona = obtener_persona(persona_id)
    datos = _preparar_datos(
        p_nombre,
        s_nombre,
        p_apellido,
        s_apellido,
        f_nacimiento,
        l_nacimiento,
        genero,
        gs_rh,
        estado_civil,
    )
    for atributo, valor in datos.items():
        setattr(persona, atributo, valor)
    persona.activo = activo
    persona.updated_user = uuid.UUID(str(usuario_id))
    persona.updated_date = datetime.now()
    _guardar()
    return persona


def cambiar_estado_persona(persona_id, activo, usuario_id):
    """Activa o desactiva sin borrar datos referenciados por otras tablas."""
    persona = obtener_persona(persona_id)
    persona.activo = activo
    persona.updated_user = uuid.UUID(str(usuario_id))
    persona.updated_date = datetime.now()
    _guardar()
    return persona
