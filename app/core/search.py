"""Helpers compartidos para interpretar filtros de búsqueda."""


def status_search_conditions(column, query):
    """Genera condiciones SQL para búsquedas en estados activo e inactivo."""
    normalized_query = query.strip().casefold()
    if not normalized_query:
        return []

    # Se aceptan ambas variantes de género para los catálogos y sus etiquetas.
    conditions = []
    if any(normalized_query in label for label in ("activo", "activa")):
        conditions.append(column.is_(True))
    if any(normalized_query in label for label in ("inactivo", "inactiva")):
        conditions.append(column.is_(False))
    return conditions
