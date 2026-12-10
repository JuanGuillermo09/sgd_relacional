(() => {
    "use strict";

    // Rellena el modal de ciudad con los datos guardados en la fila de la tabla.
    const page = document.getElementById("ciudadesPage");
    const editForm = document.getElementById("editarCiudadForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-ciudad").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // El formulario POST se dirige a la ciudad seleccionada y carga sus campos.
            editForm.action = button.dataset.ciudadUrl;
            document.getElementById("editarCiudadNombre").value =
                button.dataset.ciudadNombre || "";
            document.getElementById("editarCiudadDepartamento").value =
                button.dataset.ciudadIdDepartamento || "";
            document.getElementById("editarCiudadCodigo").value =
                button.dataset.ciudadCodigo || "";
            document.getElementById("editarCiudadActivo").checked =
                button.dataset.ciudadActivo === "true";
        });
    });

    // Mantiene el destino cuando el servidor vuelve a mostrar el formulario con errores.
    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    // Las banderas de la página controlan qué modal abrir tras validar el formulario.
    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearCiudadModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarCiudadModal")
        ).show();
    }
})();
