(() => {
    "use strict";

    const page = document.getElementById("usuariosPage");
    const editForm = document.getElementById("editarUsuarioForm");

    if (!page) {
        return;
    }

    const editImageInput = document.getElementById("editarUsuarioImagen");
    const editImagePreview = document.getElementById("editarUsuarioImagenPreview");
    const editPasswordInput = document.getElementById("editarUsuarioClave");
    const editConfirmPasswordInput = document.getElementById(
        "editarUsuarioConfirmarClave"
    );
    const createAssociationToggle = document.getElementById(
        "crearUsuarioAsociarPersona"
    );
    const createModal = document.getElementById("crearUsuarioModal");
    const createForm = createModal?.querySelector("form");
    const createPersonPanel = document.getElementById(
        "crearUsuarioPersonaPanel"
    );
    const createDataPanel = document.getElementById("crearUsuarioDatosPanel");
    const createPersonInput = document.getElementById("crearUsuarioBuscarPersona");
    const createPersonValue = document.getElementById("crearUsuarioIdPersona");
    const createPersonOptions = document.getElementById(
        "crearUsuarioOpcionesPersona"
    );
    const createNameInput = document.getElementById("crearUsuarioNombre");
    const editPersonInput = document.getElementById("editarUsuarioBuscarPersona");
    const editPersonValue = document.getElementById("editarUsuarioIdPersona");
    const editPersonOptions = document.getElementById(
        "editarUsuarioOpcionesPersona"
    );
    const editNameInput = document.getElementById("editarUsuarioNombre");

    const configurePersonPicker = (input, valueInput, options, onSelect, onClear) => {
        if (!input || !valueInput || !options) {
            return null;
        }

        const picker = input.closest("[data-person-picker]");
        const emptyMessage = options.querySelector("[data-persona-empty]");
        const searchUrl = picker?.dataset.searchUrl || "";
        let searchTimer = null;
        let requestSequence = 0;

        const hideOptions = () => {
            options.hidden = true;
            input.setAttribute("aria-expanded", "false");
        };

        const updateEmptyMessage = () => {
            if (!emptyMessage) return;
            const visibleCount = options.querySelectorAll(
                "[data-persona-option]:not([hidden])"
            ).length;
            emptyMessage.hidden = visibleCount > 0;
        };

        const showOptionsPanel = () => {
            options.hidden = false;
            input.setAttribute("aria-expanded", "true");
        };

        const filterFixedOptions = (query) => {
            const normalizedQuery = query.trim().toLocaleLowerCase();
            options.querySelectorAll("[data-persona-fixed]").forEach((option) => {
                const matches = option.textContent
                    .trim()
                    .toLocaleLowerCase()
                    .includes(normalizedQuery);
                option.hidden = !matches;
            });
        };

        const clearDynamicOptions = () => {
            options.querySelectorAll(
                "[data-persona-option]:not([data-persona-fixed])"
            ).forEach((option) => option.remove());
        };

        const renderPersonOptions = (personas) => {
            clearDynamicOptions();
            personas.forEach((persona) => {
                const option = document.createElement("button");
                option.type = "button";
                option.className = "person-picker-option";
                option.setAttribute("role", "option");
                option.setAttribute("aria-selected", "false");
                option.dataset.personaOption = "";
                option.dataset.personId = persona.id || "";
                option.dataset.personName = persona.nombre || "";
                option.textContent = persona.nombre || "";
                options.appendChild(option);
            });
            updateEmptyMessage();
        };

        const showOptions = (query) => {
            filterFixedOptions(query);

            if (!searchUrl) {
                options
                    .querySelectorAll("[data-persona-option]:not([data-persona-fixed])")
                    .forEach((option) => {
                        const matches = option.textContent
                            .trim()
                            .toLocaleLowerCase()
                            .includes(query.trim().toLocaleLowerCase());
                        option.hidden = !matches;
                    });
                updateEmptyMessage();
                showOptionsPanel();
                return;
            }

            clearDynamicOptions();
            updateEmptyMessage();
            showOptionsPanel();

            const requestId = ++requestSequence;
            window.clearTimeout(searchTimer);
            searchTimer = window.setTimeout(() => {
                fetch(`${searchUrl}?q=${encodeURIComponent(query.trim())}`, {
                    credentials: "same-origin",
                    headers: { Accept: "application/json" },
                })
                    .then((response) => {
                        if (!response.ok) {
                            throw new Error("No se pudo buscar personas.");
                        }
                        return response.json();
                    })
                    .then((personas) => {
                        if (requestId !== requestSequence) return;
                        renderPersonOptions(Array.isArray(personas) ? personas : []);
                    })
                    .catch((error) => {
                        if (requestId !== requestSequence) return;
                        console.error(error);
                        clearDynamicOptions();
                        updateEmptyMessage();
                    });
            }, 180);
        };

        const chooseOption = (option) => {
            const personId = option.dataset.personId || "";
            const personName = option.dataset.personName || "";
            valueInput.value = personId;
            input.value = personName;
            hideOptions();

            if (personId) {
                onSelect?.(personName);
            } else {
                onClear?.();
            }
        };

        input.addEventListener("focus", () => {
            if (valueInput.value) {
                input.select();
                showOptions("");
            } else {
                showOptions(input.value);
            }
        });
        input.addEventListener("input", () => {
            valueInput.value = "";
            onClear?.();
            showOptions(input.value);
        });
        input.addEventListener("keydown", (event) => {
            if (event.key === "Escape") {
                hideOptions();
            } else if (event.key === "ArrowDown" && options.hidden) {
                event.preventDefault();
                showOptions(input.value);
            } else if (event.key === "Enter" && !options.hidden) {
                const matches = [...options.querySelectorAll(
                    "[data-persona-option]:not([hidden])"
                )];
                if (matches.length === 1) {
                    event.preventDefault();
                    chooseOption(matches[0]);
                }
            }
        });
        options.addEventListener("mousedown", (event) => {
            if (event.target.closest("[data-persona-option]")) {
                event.preventDefault();
            }
        });
        options.addEventListener("click", (event) => {
            const option = event.target.closest("[data-persona-option]");
            if (option) {
                chooseOption(option);
            }
        });
        document.addEventListener("click", (event) => {
            if (picker && !picker.contains(event.target)) {
                hideOptions();
            }
        });

        return {
            clear() {
                input.value = "";
                valueInput.value = "";
                window.clearTimeout(searchTimer);
                requestSequence += 1;
                clearDynamicOptions();
                hideOptions();
                onClear?.();
            },
            hide: hideOptions,
        };
    };

    const showSelectedImage = (input, preview) => {
        input?.addEventListener("change", () => {
            const file = input.files?.[0];
            if (file) {
                preview.src = URL.createObjectURL(file);
            }
        });
    };

    showSelectedImage(editImageInput, editImagePreview);

    const createPersonPicker = configurePersonPicker(
        createPersonInput,
        createPersonValue,
        createPersonOptions,
        (personName) => {
            createNameInput.value = personName;
            createNameInput.readOnly = true;
        },
        () => {
            if (createNameInput) {
                createNameInput.readOnly = false;
            }
        }
    );

    if (createAssociationToggle && createPersonPanel && createPersonPicker) {
        const associationOption = [...createAssociationToggle.options]
            .find((option) => option.value === "si");
        const hasActivePeople =
            createModal?.dataset.hasActivePeople === "true";

        if (associationOption) {
            associationOption.disabled = !hasActivePeople;
        }

        const updateCreateFlow = () => {
            const shouldAssociate = createAssociationToggle.value === "si";
            createPersonPanel.hidden = !shouldAssociate;
            createDataPanel.hidden = !["si", "no"].includes(
                createAssociationToggle.value
            );
            createPersonInput.required = shouldAssociate;

            if (!shouldAssociate) {
                createPersonPicker.clear();
                createNameInput.readOnly = false;
            } else if (createPersonValue.value) {
                createNameInput.value = createPersonInput.value;
                createNameInput.readOnly = true;
            } else {
                createNameInput.readOnly = false;
            }
        };

        createAssociationToggle.addEventListener("change", updateCreateFlow);
        updateCreateFlow();

        createModal?.addEventListener("hidden.bs.modal", () => {
            createForm?.reset();
            createAssociationToggle.value = "";
            createPersonPicker.clear();
            createNameInput.value = "";
            createNameInput.readOnly = false;
            updateCreateFlow();
        });
    }

    const editPersonPicker = configurePersonPicker(
        editPersonInput,
        editPersonValue,
        editPersonOptions,
        (personName) => {
            editNameInput.value = personName;
            editNameInput.readOnly = true;
        },
        () => {
            if (editNameInput) {
                editNameInput.readOnly = false;
            }
        }
    );

    if (editPersonValue?.value && editNameInput) {
        editNameInput.readOnly = true;
    }

    document.querySelectorAll(".btn-editar-usuario").forEach((button) => {
        button.addEventListener("click", () => {
            if (!editForm) return;

            editForm.action = button.dataset.usuarioUrl;
            editForm.querySelector("#editarUsuarioUsuario").value =
                button.dataset.usuarioUsuario || "";
            editForm.querySelector("#editarUsuarioNombre").value =
                button.dataset.usuarioNombre || "";
            editForm.querySelector("#editarUsuarioCorreo").value =
                button.dataset.usuarioCorreo || "";
            editForm.querySelector("#editarUsuarioActivo").checked =
                button.dataset.usuarioActivo === "true";
            editImageInput.value = "";
            editImagePreview.src = button.dataset.usuarioImagenUrl;
            if (editPasswordInput) {
                editPasswordInput.value = "";
            }
            if (editConfirmPasswordInput) {
                editConfirmPasswordInput.value = "";
            }

            if (editPersonPicker && editPersonInput && editPersonValue && editPersonOptions) {
                editPersonOptions
                    .querySelectorAll("[data-injected-person]")
                    .forEach((option) => option.remove());

                const personId = button.dataset.usuarioPersonaId || "";
                const personName = button.dataset.usuarioPersonaName || "";
                const currentOption = [...editPersonOptions.querySelectorAll(
                    "[data-persona-option]"
                )].find((option) => option.dataset.personId === personId);

                if (personId && !currentOption) {
                    const option = document.createElement("button");
                    option.type = "button";
                    option.className = "person-picker-option";
                    option.setAttribute("role", "option");
                    option.setAttribute("aria-selected", "false");
                    option.dataset.personaOption = "";
                    option.dataset.personId = personId;
                    option.dataset.personName = personName;
                    option.dataset.injectedPerson = "true";
                    option.textContent =
                        button.dataset.usuarioPersonaActive === "true"
                            ? personName
                            : `${personName} (inactiva, relación actual)`;
                    editPersonOptions.appendChild(option);
                }

                editPersonValue.value = personId;
                editPersonInput.value = personName;
                editPersonPicker.hide();
                editNameInput.readOnly = Boolean(personId);
            }

            const rolePicker = editForm.querySelector("#editarUsuarioRolesPicker");
            const selectedRoles = JSON.parse(button.dataset.usuarioRoles || "[]")
                .map(String);
            const roleSearch = rolePicker?.querySelector("[data-choice-search]");
            if (roleSearch) {
                roleSearch.value = "";
            }
            rolePicker?.querySelectorAll("[data-choice]").forEach((input) => {
                input.checked = selectedRoles.includes(input.value);
                input.dispatchEvent(new Event("change", { bubbles: true }));
            });
        });
    });

    if (editForm && editForm.dataset.editUrl) {
        editForm.action = editForm.dataset.editUrl;
    }

    if (page.dataset.openCreateModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("crearUsuarioModal")
        ).show();
    }

    if (page.dataset.openEditModal === "true") {
        bootstrap.Modal.getOrCreateInstance(
            document.getElementById("editarUsuarioModal")
        ).show();
    }
})();
