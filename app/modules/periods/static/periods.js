(() => {
    "use strict";

    const editForm = document.getElementById("editarPeriodoForm");
    const editName = document.getElementById("editarPeriodoNombre");
    const editStart = document.getElementById("editarPeriodoInicio");
    const editEnd = document.getElementById("editarPeriodoFin");

    // La fila seleccionada aporta la URL y los valores que se muestran en el modal.
    document.querySelectorAll(".btn-editar-periodo").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Los valores se asignan al abrir el modal, sin una petición adicional.
            editForm.action = button.dataset.periodoUrl;
            editName.value = button.dataset.periodoNombre || "";
            editStart.value = button.dataset.periodoInicio || "";
            editEnd.value = button.dataset.periodoFin || "";
        });
    });

})();
