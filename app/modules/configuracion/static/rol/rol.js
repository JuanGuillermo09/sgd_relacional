(() => {
    "use strict";

    // Conecta los botones de la tabla con el modal de edición de roles.
    const page = document.getElementById("rolesPage");
    const editForm = document.getElementById("editarRolForm");

    if (!page) {
        return;
    }

    document.querySelectorAll(".btn-editar-rol").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            // Los atributos data-* de la fila cargan los valores del rol elegido.
            editForm.action = button.dataset.rolUrl;
            document.getElementById("editarRolNombre").value =
                button.dataset.rolNombre || "";
            document.getElementById("editarRolDescripcion").value =
                button.dataset.rolDescripcion || "";
            document.getElementById("editarRolActivo").checked =
                button.dataset.rolActivo === "true";
            const search = editForm.querySelector("[data-choice-search]");
            if (search) {
                search.value = "";
                search.dispatchEvent(new Event("input", { bubbles: true }));
            }
            setSelectedOptions(
                editForm,
                button.dataset.rolPermisos
            );
        });
    });

    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearRolModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarRolModal")
        ).show();
    }

    function setSelectedOptions(form, serializedValues) {
        // El backend espera los IDs seleccionados como campos repetidos del formulario.
        const values = new Set(
            JSON.parse(serializedValues || "[]").map(String)
        );
        form.querySelectorAll('input[name="permisos"][data-choice]')
            .forEach((input) => {
                input.checked = values.has(input.value);
                input.dispatchEvent(new Event("change", { bubbles: true }));
            });
    }
})();
