(() => {
    "use strict";

    const editForm = document.getElementById("editarUnidadForm");

    // Cada botón de la tabla aporta los valores iniciales y la URL de actualización.
    document.querySelectorAll(".btn-editar-unidad").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Se asignan los valores antes de que Bootstrap muestre el modal.
            editForm.action = button.dataset.unidadUrl;
            document.getElementById("editarUnidadCodigo").value =
                button.dataset.unidadCodigo || "";
            document.getElementById("editarUnidadNombre").value =
                button.dataset.unidadNombre || "";
            document.getElementById("editarUnidadDescripcion").value =
                button.dataset.unidadDescripcion || "";
            const liderSelect = document.getElementById("editarUnidadSupervisor");
            if (window.SgdAjaxSelect) {
                window.SgdAjaxSelect.setValue(
                    liderSelect,
                    button.dataset.unidadSupervisor || "",
                    button.dataset.unidadSupervisorNombre || ""
                );
            } else {
                liderSelect.value = button.dataset.unidadSupervisor || "";
            }
            document.getElementById("editarUnidadActiva").checked =
                button.dataset.unidadActiva === "true";
        });
    });

})();
