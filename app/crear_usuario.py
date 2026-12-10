
from werkzeug.security import generate_password_hash
import psycopg2
from getpass import getpass

usuario = "juan.cardenas"

# Solicitar nueva contraseña
password = getpass("Ingresa la nueva contraseña: ")

if not password:
    raise ValueError("La contraseña no puede estar vacía")

confirmacion = getpass("Confirma la nueva contraseña: ")

if password != confirmacion:
    raise ValueError("Las contraseñas no coinciden")

# Generar hash
clave_hash = generate_password_hash(password)

conexion = None
cursor = None

try:
    conexion = psycopg2.connect(
        host="localhost",
        database="bdsgd_relacional",
        user="postgres",
        password="Juan",
        port="5432"
    )

    cursor = conexion.cursor()

    cursor.execute("""
        UPDATE public.iam_usuarios
        SET clave = %s,
            updated_date = CURRENT_TIMESTAMP
        WHERE usuario = %s
        RETURNING usuario, nombre, correo;
    """, (clave_hash, usuario))

    resultado = cursor.fetchone()

    if resultado:
        conexion.commit()
        print("\n¡Contraseña actualizada correctamente!")
        print("Usuario:", resultado[0])
        print("Nombre:", resultado[1])
        print("Correo:", resultado[2])
    else:
        conexion.rollback()
        print("No se encontró el usuario.")

except Exception as e:
    if conexion:
        conexion.rollback()
    print("Error:", repr(e))

finally:
    if cursor:
        cursor.close()
    if conexion:
        conexion.close()
