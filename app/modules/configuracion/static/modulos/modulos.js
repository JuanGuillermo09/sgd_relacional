
(() => {
    "use strict";

    const page = document.getElementById("modulosPage");
    const editForm = document.getElementById("editarModuloForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-modulo").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Establecer la URL del módulo seleccionado
            editForm.action = button.dataset.moduloUrl;

            document.getElementById("editarModuloNombre").value =
                button.dataset.moduloNombre || "";

            document.getElementById("editarModuloDescripcion").value =
                button.dataset.moduloDescripcion || "";

            document.getElementById("editarModuloIcono").value =
                button.dataset.moduloIcono || "";

            document.getElementById("editarModuloEndpoint").value =
                button.dataset.moduloEndpoint || "";

            document.getElementById("editarModuloActivo").checked =
                button.dataset.moduloActivo === "true";

            // Obtener las acciones del módulo
            const acciones = JSON.parse(
                button.dataset.moduloAcciones || "[]"
            );

            document.getElementById("acciones-modulo").innerHTML =
                acciones.length
                    ? acciones.map(a =>
                        `<li><span class="badge bg-secondary">${a.etiqueta}</span></li>`
                    ).join("")
                    : '<li class="text-muted">Sin acciones registradas.</li>';
        });
    });

    // Abrir modal automáticamente si hubo errores al guardar
    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarModuloModal")
        ).show();
    }
})();
