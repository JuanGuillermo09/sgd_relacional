(() => {
    "use strict";

    // Mejora cada selector de tarjetas sin depender de un único formulario o modal.
    document.querySelectorAll("[data-choice-picker]").forEach((picker) => {
        const inputs = Array.from(picker.querySelectorAll("[data-choice]"));
        const search = picker.querySelector("[data-choice-search]");
        const statusFilter = picker.querySelector("[data-choice-status]");
        const count = picker.querySelector("[data-choice-count]");
        const clearButton = picker.querySelector("[data-choice-clear]");

        // Mantiene la búsqueda, el contador y el estado visual en sincronía.
        const refresh = () => {
            const query = (search?.value || "").trim().toLocaleLowerCase();
            const status = statusFilter?.value || "all";
            let selectedCount = 0;

            inputs.forEach((input) => {
                const card = input.closest("[data-choice-card]");
                const matchesSearch = card.textContent.toLocaleLowerCase().includes(query);
                const matchesStatus =
                    status === "all" ||
                    card.classList.contains(
                        status === "active" ? "permission-active" : "permission-inactive"
                    );
                card.hidden = !(matchesSearch && matchesStatus);
                card.classList.toggle("is-selected", input.checked);
                if (input.checked) {
                    selectedCount += 1;
                }
            });

            if (count) {
                count.textContent =
                    `${selectedCount} seleccionado${selectedCount === 1 ? "" : "s"}`;
            }
        };

        // Los cambios desde teclado, ratón o código reutilizan la misma actualización.
        inputs.forEach((input) => input.addEventListener("change", refresh));
        search?.addEventListener("input", refresh);
        statusFilter?.addEventListener("change", refresh);
        clearButton?.addEventListener("click", () => {
            // Limpiar conserva el buscador y desmarca todas las opciones del selector.
            inputs.forEach((input) => {
                input.checked = false;
            });
            refresh();
        });

        refresh();
    });
})();
