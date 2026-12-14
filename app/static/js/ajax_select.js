/*
 * Convierte los desplegables de los formularios en selectores con búsqueda.
 * Si el select define data-search-url consulta las opciones por AJAX; si no,
 * filtra localmente las opciones ya renderizadas.
 */
(() => {
    "use strict";

    const SELECTOR = [
        "form select.form-select",
        ":not([data-select-picker-ready])",
        ":not([data-no-select-picker])",
        ":not([data-choice-status])",
        ":not([multiple])",
    ].join("");
    const EMPTY_LABEL = /^selecciona una opci[oó]n$/i;

    const normalizeText = (value) =>
        String(value || "")
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .toLocaleLowerCase();

    const toOption = (item) => ({
        value: String(item?.value ?? item?.id ?? ""),
        label: String(item?.label ?? item?.nombre ?? item?.text ?? ""),
    });

    const fetchOptions = async (url, params) => {
        const target = new URL(url, window.location.origin);
        Object.entries(params).forEach(([key, value]) => {
            if (value !== undefined && value !== null && value !== "") {
                target.searchParams.set(key, value);
            }
        });
        const response = await fetch(target, {
            credentials: "same-origin",
            headers: { Accept: "application/json" },
        });
        if (!response.ok) {
            throw new Error("No se pudieron cargar las opciones.");
        }
        const data = await response.json();
        if (Array.isArray(data)) {
            return data.map(toOption);
        }
        return data ? [toOption(data)] : [];
    };

    const initSelect = (select) => {
        if (!select || select.dataset.selectPickerReady === "true") {
            return;
        }
        select.dataset.selectPickerReady = "true";

        const options = [...select.options];
        const emptyOption = options.find(
            (option) =>
                option.value === "" ||
                option.value === "0" ||
                EMPTY_LABEL.test(option.textContent.trim())
        );
        const emptyValue = emptyOption ? emptyOption.value : "";
        const searchUrl = select.dataset.searchUrl || "";
        const selectedOption = select.selectedOptions[0];
        const selectedLabel =
            selectedOption &&
            selectedOption.value !== emptyValue &&
            !EMPTY_LABEL.test(selectedOption.textContent.trim())
                ? selectedOption.textContent.trim()
                : "";

        const wrapper = document.createElement("div");
        wrapper.className = "select-picker";

        const input = document.createElement("input");
        input.type = "search";
        input.className = "form-control select-picker-input";
        input.placeholder =
            select.dataset.placeholder ||
            (emptyOption && EMPTY_LABEL.test(emptyOption.textContent.trim())
                ? "Buscar..."
                : "Buscar...");
        input.autocomplete = "off";
        input.setAttribute("role", "combobox");
        input.setAttribute("aria-autocomplete", "list");
        input.setAttribute("aria-expanded", "false");

        const panel = document.createElement("div");
        panel.className = "select-picker-options";
        panel.setAttribute("role", "listbox");
        panel.hidden = true;

        const emptyMessage = document.createElement("div");
        emptyMessage.className = "select-picker-empty";
        emptyMessage.textContent =
            select.dataset.emptyMessage || "No se encontraron coincidencias.";
        emptyMessage.hidden = true;
        panel.appendChild(emptyMessage);

        wrapper.append(input, panel);
        select.insertAdjacentElement("afterend", wrapper);
        select.classList.add("select-picker-native");
        select.setAttribute("aria-hidden", "true");
        select.tabIndex = -1;

        const wasRequired = select.required;
        if (wasRequired) {
            select.required = false;
            input.setAttribute("aria-required", "true");
        }

        let searchTimer = null;
        let requestSequence = 0;

        const hideOptions = () => {
            panel.hidden = true;
            input.setAttribute("aria-expanded", "false");
        };

        const showOptions = () => {
            panel.hidden = false;
            input.setAttribute("aria-expanded", "true");
        };

        const clearDynamicOptions = () => {
            panel
                .querySelectorAll("[data-select-option]")
                .forEach((option) => option.remove());
        };

        const updateEmptyMessage = () => {
            const visibleCount = panel.querySelectorAll(
                "[data-select-option]:not([hidden])"
            ).length;
            emptyMessage.hidden = visibleCount > 0;
        };

        const addOption = (value, label) => {
            const normalizedValue = String(value);
            let option = [...select.options].find(
                (item) => item.value === normalizedValue
            );
            if (!option) {
                option = document.createElement("option");
                option.value = normalizedValue;
                select.appendChild(option);
            }
            if (label) {
                option.textContent = label;
            }
            return option;
        };

        const chooseOption = (value, label) => {
            requestSequence += 1;
            window.clearTimeout(searchTimer);
            const normalizedValue = String(value);
            if (normalizedValue === emptyValue) {
                select.value = emptyValue;
                input.value = "";
            } else {
                addOption(normalizedValue, label);
                select.value = normalizedValue;
                input.value = label;
            }
            wrapper.classList.remove("is-invalid");
            hideOptions();
            select.dispatchEvent(new Event("change", { bubbles: true }));
        };

        const appendOption = (item) => {
            const button = document.createElement("button");
            button.type = "button";
            button.className = "select-picker-option";
            button.dataset.selectOption = "";
            button.dataset.value = item.value;
            button.dataset.label = item.label;
            button.setAttribute("role", "option");
            button.setAttribute(
                "aria-selected",
                String(item.value === select.value)
            );
            button.textContent = item.label;
            panel.insertBefore(button, emptyMessage);
        };

        const renderOptions = (items, query = "") => {
            clearDynamicOptions();
            emptyMessage.textContent =
                select.dataset.emptyMessage ||
                "No se encontraron coincidencias.";
            const normalizedQuery = normalizeText(query);
            const filterLocally = !searchUrl;
            let rendered = 0;
            let hasEmptyOption = false;

            items.forEach((item) => {
                if (item.value === emptyValue) {
                    hasEmptyOption = true;
                }
                if (
                    filterLocally &&
                    normalizedQuery &&
                    !normalizeText(item.label).includes(normalizedQuery)
                ) {
                    return;
                }
                appendOption(item);
                rendered += 1;
            });

            // Permite quitar una selección opcional desde el mismo buscador.
            if (emptyValue === "" && !hasEmptyOption && !normalizedQuery) {
                appendOption({
                    value: "",
                    label:
                        select.dataset.emptyLabel ||
                        emptyOption?.textContent.trim() ||
                        "Sin especificar",
                });
                rendered += 1;
            }

            emptyMessage.hidden = rendered > 0;
            showOptions();
        };

        const localOptions = () =>
            [...select.options]
                .filter((option) => !option.disabled)
                .filter((option) => option !== emptyOption || emptyValue === "")
                .filter((option) => option.value !== "" || emptyValue === "")
                .map((option) => ({
                    value: option.value,
                    label: option.textContent.trim() || option.value,
                }));

        const showFilteredOptions = (query = "") => {
            if (!searchUrl) {
                renderOptions(localOptions(), query);
                return;
            }

            const requestId = ++requestSequence;
            window.clearTimeout(searchTimer);
            searchTimer = window.setTimeout(() => {
                fetchOptions(searchUrl, { q: query.trim() })
                    .then((items) => {
                        if (requestId !== requestSequence) return;
                        renderOptions(items, query);
                    })
                    .catch((error) => {
                        if (requestId !== requestSequence) return;
                        console.error(error);
                        clearDynamicOptions();
                        emptyMessage.textContent =
                            "No se pudieron cargar las opciones.";
                        emptyMessage.hidden = false;
                        showOptions();
                    });
            }, query ? 180 : 0);
        };

        const syncFromSelect = () => {
            const value = select.value;
            const option = [...select.options].find(
                (item) => item.value === value
            );
            const label = option ? option.textContent.trim() : "";

            if (!value || value === emptyValue) {
                input.value = "";
                return;
            }

            if (label && !EMPTY_LABEL.test(label)) {
                input.value = label;
                return;
            }

            input.value = "";
            if (!searchUrl) {
                return;
            }

            const requestId = ++requestSequence;
            fetchOptions(searchUrl, { id: value })
                .then((items) => {
                    if (requestId !== requestSequence) return;
                    const item =
                        items.find((candidate) => candidate.value === value) ||
                        items[0];
                    if (!item || select.value !== value) return;
                    addOption(item.value, item.label);
                    input.value = item.label;
                })
                .catch((error) => {
                    console.error(error);
                });
        };

        input.value = selectedLabel;

        input.addEventListener("focus", () => {
            if (select.value && select.value !== emptyValue) {
                input.select();
                showFilteredOptions("");
            } else {
                showFilteredOptions(input.value);
            }
        });

        input.addEventListener("input", () => {
            if (select.value !== emptyValue) {
                select.value = emptyValue;
            }
            wrapper.classList.remove("is-invalid");
            showFilteredOptions(input.value);
        });

        input.addEventListener("keydown", (event) => {
            if (event.key === "Escape") {
                hideOptions();
            } else if (event.key === "ArrowDown" && panel.hidden) {
                event.preventDefault();
                showFilteredOptions(input.value);
            } else if (event.key === "Enter" && !panel.hidden) {
                const matches = [
                    ...panel.querySelectorAll(
                        "[data-select-option]:not([hidden])"
                    ),
                ];
                if (matches.length === 1) {
                    event.preventDefault();
                    chooseOption(
                        matches[0].dataset.value,
                        matches[0].dataset.label
                    );
                }
            }
        });

        panel.addEventListener("mousedown", (event) => {
            if (event.target.closest("[data-select-option]")) {
                event.preventDefault();
            }
        });

        panel.addEventListener("click", (event) => {
            const option = event.target.closest("[data-select-option]");
            if (option) {
                chooseOption(option.dataset.value, option.dataset.label);
            }
        });

        select.addEventListener("change", syncFromSelect);

        document.addEventListener("click", (event) => {
            if (!wrapper.contains(event.target)) {
                hideOptions();
            }
        });

        const form = select.closest("form");
        if (form && wasRequired) {
            form.addEventListener("submit", (event) => {
                if (select.value && select.value !== emptyValue) {
                    return;
                }
                event.preventDefault();
                wrapper.classList.add("is-invalid");
                input.focus();
            });
        }

        const modal = select.closest(".modal");
        if (modal) {
            modal.addEventListener("hidden.bs.modal", () => {
                hideOptions();
                syncFromSelect();
            });
        }

        if (select.value && select.value !== emptyValue && !selectedLabel) {
            syncFromSelect();
        }
    };

    const enhanceAll = (root = document) => {
        root.querySelectorAll(SELECTOR).forEach(initSelect);
    };

    const setValue = (select, value, label = "") => {
        if (!select) return;
        const normalizedValue =
            value === null || value === undefined ? "" : String(value);
        let option = [...select.options].find(
            (item) => item.value === normalizedValue
        );
        if (!option) {
            option = document.createElement("option");
            option.value = normalizedValue;
            select.appendChild(option);
        }
        if (label) {
            option.textContent = label;
        }
        select.value = normalizedValue;
        select.dispatchEvent(new Event("change", { bubbles: true }));
    };

    window.SgdAjaxSelect = {
        enhanceAll,
        setValue,
        sync: (select) => {
            select?.dispatchEvent(new Event("change", { bubbles: true }));
        },
    };

    enhanceAll();
})();
