(() => {
    "use strict";

    const editForm = document.getElementById("editarPersonaForm");
    const fieldMap = {
        pNombre: "editarPersonaPNombre",
        sNombre: "editarPersonaSNombre",
        pApellido: "editarPersonaPApellido",
        sApellido: "editarPersonaSApellido",
        nacimiento: "editarPersonaNacimiento",
        ciudad: "editarPersonaCiudad",
        genero: "editarPersonaGenero",
        gsRh: "editarPersonaGsRh",
        estadoCivil: "editarPersonaEstadoCivil",
    };

    document.querySelectorAll(".btn-editar-persona").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            editForm.action = button.dataset.personaUrl;
            Object.entries(fieldMap).forEach(([key, elementId]) => {
                const field = document.getElementById(elementId);
                const datasetKey = `persona${key.charAt(0).toUpperCase()}${key.slice(1)}`;
                if (field) field.value = button.dataset[datasetKey] || "";
            });
            document.getElementById("editarPersonaActiva").checked =
                button.dataset.personaActiva === "true";
        });
    });

    const editState = document.getElementById("peopleEditState");
    if (editState && editForm) {
        editForm.action = editState.dataset.editUrl;
        const fields = {
            pNombre: "editarPersonaPNombre",
            sNombre: "editarPersonaSNombre",
            pApellido: "editarPersonaPApellido",
            sApellido: "editarPersonaSApellido",
            nacimiento: "editarPersonaNacimiento",
            ciudad: "editarPersonaCiudad",
            genero: "editarPersonaGenero",
            gsRh: "editarPersonaGsRh",
            estadoCivil: "editarPersonaEstadoCivil",
        };
        Object.entries(fields).forEach(([key, elementId]) => {
            document.getElementById(elementId).value =
                editState.dataset[key] || "";
        });
        document.getElementById("editarPersonaActiva").checked =
            editState.dataset.activa === "true";
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarPersonaModal")
        ).show();
    }

    if (document.querySelector("[data-people-open-create]")) {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearPersonaModal")
        ).show();
    }

    document.querySelectorAll("[data-confirm-status]").forEach((form) => {
        form.addEventListener("submit", (event) => {
            if (!window.confirm(form.dataset.confirmStatus)) {
                event.preventDefault();
            }
        });
    });
})();
