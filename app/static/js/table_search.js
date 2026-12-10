(() => {
    "use strict";

    // Restaura el cursor después de que una búsqueda recarga la página.
    const focusRestoreKey = "tableSearch.focusPosition";
    const savedFocusPosition = window.sessionStorage.getItem(focusRestoreKey);
    if (savedFocusPosition !== null) {
        window.sessionStorage.removeItem(focusRestoreKey);
        const searchInput = document.querySelector(
            'form[data-table-search] input[name="q"]'
        );
        if (searchInput) {
            searchInput.focus();
            const savedPosition = Number(savedFocusPosition);
            const cursorPosition = Number.isFinite(savedPosition)
                ? Math.min(Math.max(savedPosition, 0), searchInput.value.length)
                : searchInput.value.length;
            searchInput.setSelectionRange(cursorPosition, cursorPosition);
        }
    }

    document.querySelectorAll("form[data-table-search]").forEach((form) => {
        const input = form.querySelector('input[name="q"]');
        if (!input) return;

        // Guarda la selección para que el usuario continúe escribiendo en el mismo punto.
        const rememberFocusPosition = () => {
            const cursorPosition = Number.isInteger(input.selectionStart)
                ? input.selectionStart
                : input.value.length;
            window.sessionStorage.setItem(focusRestoreKey, String(cursorPosition));
        };

        let timeout;
        // Espera brevemente antes de enviar para no recargar por cada tecla.
        input.addEventListener("input", () => {
            window.clearTimeout(timeout);
            timeout = window.setTimeout(() => {
                if (typeof form.requestSubmit === "function") {
                    form.requestSubmit();
                } else {
                    rememberFocusPosition();
                    form.submit();
                }
            }, 400);
        });

        form.addEventListener("submit", () => {
            window.clearTimeout(timeout);
            rememberFocusPosition();
        });
    });
})();
