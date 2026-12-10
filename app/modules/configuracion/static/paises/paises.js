(() => {
    "use strict";

    // Sincroniza la fila del país elegido con el formulario del modal de edición.
    const page = document.getElementById("paisesPage");
    const editForm = document.getElementById("editarPaisForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-pais").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Los valores viajan en atributos data-* renderizados junto a cada fila.
            editForm.action = button.dataset.paisUrl;
            document.getElementById("editarPaisNombre").value =
                button.dataset.paisNombre || "";
            document.getElementById("editarPaisIso2").value =
                button.dataset.paisIso2 || "";
            document.getElementById("editarPaisIso3").value =
                button.dataset.paisIso3 || "";
            document.getElementById("editarPaisCodigo").value =
                button.dataset.paisCodigo || "";
            document.getElementById("editarPaisCodigoTelefonico").value =
                button.dataset.paisCodigoTelefonico || "";
            document.getElementById("editarPaisBandera").value =
                button.dataset.paisBandera || "";
            document.getElementById("editarPaisActivo").checked =
                button.dataset.paisActivo === "true";
        });
    });

    // Si la respuesta del servidor reabre el modal, restaura también su destino POST.
    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    // El servidor activa estas banderas al devolver formularios con errores.
    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearPaisModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarPaisModal")
        ).show();
    }
})();
