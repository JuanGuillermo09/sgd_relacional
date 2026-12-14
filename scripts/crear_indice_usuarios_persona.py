"""Crea el índice único que impide asociar una persona a más de un usuario.

Uso:
    python -m scripts.crear_indice_usuarios_persona

El script es idempotente y se detiene si encuentra duplicados existentes.
"""

from sqlalchemy import text

from app import create_app
from app.extensions import db

INDEX_NAME = "uq_usuarios_persona"


def main():
    app = create_app()

    with app.app_context():
        duplicates = db.session.execute(
            text(
                """
                SELECT id_persona, COUNT(*) AS total
                FROM iam_usuarios
                WHERE id_persona IS NOT NULL
                GROUP BY id_persona
                HAVING COUNT(*) > 1
                """
            )
        ).fetchall()

        if duplicates:
            print("No se creó el índice: existen personas asociadas a varios usuarios.")
            for persona_id, total in duplicates:
                print(f"  - {persona_id}: {total} usuarios")
            return 1

        db.session.execute(
            text(
                f"""
                CREATE UNIQUE INDEX IF NOT EXISTS {INDEX_NAME}
                ON iam_usuarios (id_persona)
                WHERE id_persona IS NOT NULL
                """
            )
        )
        db.session.commit()
        print(f"Índice {INDEX_NAME} verificado correctamente.")
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
