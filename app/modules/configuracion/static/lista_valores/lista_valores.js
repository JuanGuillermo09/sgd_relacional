(() => {
    "use strict";

    // Completa el modal de edición con el valor seleccionado de la lista.
    const page = document.getElementById("listaValoresPage");
    const editForm = document.getElementById("editarListaValoresForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-lista-valores").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;


            // La categoría y el resto de datos se leen del botón de la fila.
            editForm.action = button.dataset.listaValoresUrl;
            document.getElementById("editarListaValoresNombre").value =
                button.dataset.listaValoresNombre || "";
            const categoriaSelect = document.getElementById("editarListaValoresCategoria");
            if (window.SgdAjaxSelect) {
                window.SgdAjaxSelect.setValue(
                    categoriaSelect,
                    button.dataset.listaValoresIdCategoria || "",
                    button.dataset.listaValoresCategoriaNombre || ""
                );
            } else {
                categoriaSelect.value = button.dataset.listaValoresIdCategoria || "";
            }
            document.getElementById("editarListaValoresCodigo").value =
                button.dataset.listaValoresCodigo || "";
            document.getElementById("editarListaValoresDescripcion").value =
                button.dataset.listaValoresDescripcion || "";
            document.getElementById("editarListaValoresOrden").value =
                button.dataset.listaValoresOrden || "";
            document.getElementById("editarListaValoresActivo").checked =
                button.dataset.listaValoresActivo === "true";
        });
    });

    // El destino permite volver a enviar tras una respuesta con errores de validación.
    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    // La ruta indica si debe reabrirse el modal de alta o el de edición.
    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearListaValoresModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarListaValoresModal")
        ).show();
    }
})();
