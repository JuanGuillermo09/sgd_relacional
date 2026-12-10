(() => {
    "use strict";

    // Controla el modal de categoría usado para crear y editar registros.
    const page = document.getElementById("categoriaPage");
    const editForm = document.getElementById("editarCategoriaForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-categoria").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Cada botón incluye la URL y los campos de su categoría en data-*.
            editForm.action = button.dataset.categoriaUrl;
            document.getElementById("editarCategoriaNombre").value =
                button.dataset.categoriaNombre || "";
            document.getElementById("editarCategoriaCodigo").value =
                button.dataset.categoriaCodigo || "";
            document.getElementById("editarCategoriaDescripcion").value =
                button.dataset.categoriaDescripcion || "";
            document.getElementById("editarCategoriaActivo").checked =
                button.dataset.categoriaActivo === "true";
        });
    });

    // Restaura la URL del formulario si la página se renderizó tras un error.
    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    // Solo se abre automáticamente el modal marcado por la ruta que respondió.
    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearCategoriaModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarCategoriaModal")
        ).show();
    }
})();
