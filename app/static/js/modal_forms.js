(() => {
    "use strict";

    // Todos los formularios dentro de un modal vuelven a su estado inicial al cerrarse.
    document.querySelectorAll(".modal").forEach((modal) => {
        modal.addEventListener("hidden.bs.modal", () => {
            if (modal.id === "perfilModal") {
                return;
            }

            modal.querySelectorAll("form").forEach((form) => {
                // Se limpian también los formularios de edición, cuyos valores iniciales
                // pueden venir cargados desde la fila seleccionada.
                form.querySelectorAll("input, textarea, select").forEach((field) => {
                    if (field.name === "csrf_token") {
                        return;
                    }

                    if (field.type === "checkbox" || field.type === "radio") {
                        field.checked = false;
                    } else if (field.tagName === "SELECT") {
                        field.selectedIndex = 0;
                    } else {
                        field.value = "";
                    }
                });

                // Los selectores con placeholder siempre regresan a la primera opción.
                form.querySelectorAll("select").forEach((select) => {
                    if (select.options.length) {
                        select.selectedIndex = 0;
                    }
                });

                form.querySelectorAll(".is-invalid").forEach((field) => {
                    field.classList.remove("is-invalid");
                });

                // Elimina los mensajes de validación renderizados por el servidor.
                form.querySelectorAll(".text-danger.small").forEach((message) => {
                    message.remove();
                });
            });
        });
    });
})();
