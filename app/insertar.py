import re
import uuid
import unicodedata

import pdfplumber
from sqlalchemy.dialects.postgresql import insert

from app import create_app, db                      # ajusta si tu factory se llama distinto
from app.modules.configuracion.models.departamentos import CfgDepartamentos   # nombre exacto de tu clase
from app.modules.configuracion.models.ciudades import CfgCiudades

# ====== CONFIGURA ESTO ======
RUTA_PDF = r"C:\python\sgd_relacional\Municipios_2012.pdf"
USUARIO_UUID = uuid.UUID("6fc71baa-4506-4def-88ed-95c234df510a")
# ============================

# Código de departamento (2 dígitos) -> nombre
CODIGOS_DEPTO = {
    "05": "Antioquia", "08": "Atlántico", "11": "Bogotá", "13": "Bolívar",
    "15": "Boyacá", "17": "Caldas", "18": "Caquetá", "19": "Cauca",
    "20": "Cesar", "23": "Córdoba", "25": "Cundinamarca", "27": "Chocó",
    "41": "Huila", "44": "La Guajira", "47": "Magdalena", "50": "Meta",
    "52": "Nariño", "54": "Norte de Santander", "63": "Quindío",
    "66": "Risaralda", "68": "Santander", "70": "Sucre", "73": "Tolima",
    "76": "Valle del Cauca", "81": "Arauca", "85": "Casanare",
    "86": "Putumayo", "88": "San Andrés", "91": "Amazonas",
    "94": "Guainía", "95": "Guaviare", "97": "Vaupés", "99": "Vichada",
}

# Código de 5 dígitos + nombre (soporta varias columnas por línea)
PATRON = re.compile(r"(\d{5})\s+(.+?)(?=\s+\d{5}\s|$)")


def normalizar(texto):
    """Normaliza un nombre para compararlo sin tildes ni diferencias de mayúsculas."""
    texto = unicodedata.normalize("NFD", texto)
    texto = "".join(c for c in texto if unicodedata.category(c) != "Mn")
    return re.sub(r"[^A-Z ]", "", texto.upper()).strip()


def leer_municipios(ruta):
    """Extrae códigos y nombres de municipios de cada línea del PDF."""
    municipios = {}
    with pdfplumber.open(ruta) as pdf:
        for pagina in pdf.pages:
            for linea in (pagina.extract_text() or "").splitlines():
                for codigo, nombre in PATRON.findall(linea.strip()):
                    municipios[codigo] = nombre.strip()
    return municipios


def mapa_deptos():
    """Devuelve {'05': id_departamento, ...} buscando por nombre."""
    en_bd = {normalizar(d.nombre): d.id_departamento
             for d in CfgDepartamentos.query.all()}
    mapa = {}
    for cod, nombre in CODIGOS_DEPTO.items():
        clave = normalizar(nombre)
        id_depto = en_bd.get(clave)
        if id_depto is None:   # coincidencia parcial (ej. "Bogotá D.C.", "San Andrés y Providencia")
            for nombre_bd, id_bd in en_bd.items():
                if clave in nombre_bd or nombre_bd in clave:
                    id_depto = id_bd
                    break
        if id_depto is not None:
            mapa[cod] = id_depto
    return mapa


def main():
    """Carga los municipios del PDF y los inserta sin duplicar registros existentes."""
    app = create_app("development")
    with app.app_context():
        deptos = mapa_deptos()
        municipios = leer_municipios(RUTA_PDF)
        print(f"Municipios leídos del PDF: {len(municipios)}")
        print("Primeros 5:", list(municipios.items())[:5])

        filas, sin_depto = [], set()
        for codigo, nombre in municipios.items():
            id_depto = deptos.get(codigo[:2])
            if id_depto is None:
                sin_depto.add(codigo[:2])
                continue
            filas.append({
                "id_departamento": id_depto,
                "nombre": nombre[:100],
                "codigo": codigo,
                "activo": True,
                "created_user": USUARIO_UUID,
                "updated_user": USUARIO_UUID,
            })

        if sin_depto:
            print("Departamentos NO encontrados en tu BD (códigos):", sorted(sin_depto))

        if not filas:
            print("No hay nada que insertar.")
            return

        # Inserta de a 500 para no armar una sentencia gigante
        for i in range(0, len(filas), 500):
            lote = filas[i:i + 500]
            stmt = insert(CfgCiudades).values(lote).on_conflict_do_nothing(
                constraint="uq_ciudad_depto_nombre"
            )
            db.session.execute(stmt)
        db.session.commit()
        print(f"Insertadas (o ya existentes): {len(filas)}")


if __name__ == "__main__":
    main()