(() => {
    "use strict";

    // Carga el departamento seleccionado en el modal de edición compartido.
    const page = document.getElementById("departamentosPage");
    const editForm = document.getElementById("editarDepartamentoForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-departamento").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Los atributos de la fila contienen el endpoint y los valores a editar.
            editForm.action = button.dataset.departamentoUrl;
            document.getElementById("editarDepartamentoNombre").value =
                button.dataset.departamentoNombre || "";
            const paisSelect = document.getElementById("editarDepartamentoPais");
            if (window.SgdAjaxSelect) {
                window.SgdAjaxSelect.setValue(
                    paisSelect,
                    button.dataset.departamentoIdPais || "",
                    button.dataset.departamentoPaisNombre || ""
                );
            } else {
                paisSelect.value = button.dataset.departamentoIdPais || "";
            }
            document.getElementById("editarDepartamentoCodigo").value =
                button.dataset.departamentoCodigo || "";
            document.getElementById("editarDepartamentoActivo").checked =
                button.dataset.departamentoActivo === "true";
        });
    });

    // Conserva el destino de edición cuando el backend volvió a renderizar el modal.
    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    // Reabre el modal correcto después de una respuesta de validación.
    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearDepartamentoModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarDepartamentoModal")
        ).show();
    }
})();
