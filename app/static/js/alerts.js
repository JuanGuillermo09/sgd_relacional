/* Centraliza los mensajes flash de Flask y las confirmaciones SweetAlert2. */
(() => {
    "use strict";

    const messagesElement = document.getElementById("flash-messages");
    let messages = [];

    if (messagesElement) {
        try {
            messages = JSON.parse(messagesElement.textContent);
        } catch (error) {
            console.error("No se pudieron leer los mensajes flash.", error);
            return;
        }

        if (!Array.isArray(messages)) {
            console.error("Los mensajes flash deben recibirse como una lista.");
            return;
        }
    }

    if (!window.Swal) {
        console.error("SweetAlert2 no está disponible; revisa el orden de carga de sus archivos.");
        return;
    }

    const categoryIcons = {
        success: "success",
        danger: "error",
        error: "error",
        warning: "warning",
        info: "info",
    };

    const categoryTitles = {
        success: "Éxito",
        danger: "Error",
        error: "Error",
        warning: "Atención",
        info: "Información",
    };

    const sharedOptions = {
        buttonsStyling: false,
        customClass: {
            popup: "sgd-swal-popup",
            confirmButton: "sgd-swal-confirm",
            cancelButton: "sgd-swal-cancel",
        },
    };

    // Muestra los mensajes en secuencia para evitar que las ventanas se superpongan.
    const showFlashMessages = async () => {
        for (const item of messages) {
            if (!Array.isArray(item) || item.length < 2) {
                console.error("Se recibió un mensaje flash con formato inválido.", item);
                continue;
            }

            const [category, message] = item;
            const normalizedCategory = String(category || "info").toLowerCase();
            const icon = categoryIcons[normalizedCategory] || "info";

            await window.Swal.fire({
                ...sharedOptions,
                icon,
                title: categoryTitles[normalizedCategory] || "Información",
                text: String(message),
                confirmButtonText: "Aceptar",
            });
        }
    };

    void showFlashMessages();

    // Reemplaza confirm() nativo en los formularios marcados con data-swal-confirm.
    document.addEventListener("submit", async (event) => {
        const form = event.target;

        if (!(form instanceof HTMLFormElement) || !form.hasAttribute("data-swal-confirm")) {
            return;
        }

        if (form.dataset.swalConfirmed === "true") {
            delete form.dataset.swalConfirmed;
            return;
        }

        event.preventDefault();

        const result = await window.Swal.fire({
            ...sharedOptions,
            icon: "warning",
            title: form.dataset.swalConfirmTitle || "¿Confirmas esta acción?",
            text: form.dataset.swalConfirm,
            showCancelButton: true,
            confirmButtonText: form.dataset.swalConfirmButton || "Sí, continuar",
            cancelButtonText: form.dataset.swalCancelButton || "Cancelar",
        });

        if (result.isConfirmed) {
            form.dataset.swalConfirmed = "true";
            form.requestSubmit();
        }
    });
})();
