/* Vista previa de imagen y restauración del lugar de nacimiento del perfil. */
(() => {
    "use strict";

    const modal = document.getElementById("perfilModal");
    if (!modal) return;

    /* ---------- Vista previa de la imagen de perfil ---------- */
    const input = document.getElementById("perfilImagen");
    const preview = document.getElementById("perfilImagenPreview");

    if (input && preview) {
        const originalSrc = preview.dataset.originalSrc || preview.src;
        let objectUrl = null;

        const revokeObjectUrl = () => {
            if (objectUrl) {
                URL.revokeObjectURL(objectUrl);
                objectUrl = null;
            }
        };

        input.addEventListener("change", () => {
            const file = input.files?.[0];

            revokeObjectUrl();

            if (!file) {
                preview.src = originalSrc;
                return;
            }

            objectUrl = URL.createObjectURL(file);
            preview.src = objectUrl;
        });

        // Al cerrar el modal se descarta la selección y se restaura la imagen actual.
        modal.addEventListener("hidden.bs.modal", () => {
            revokeObjectUrl();
            input.value = "";
            preview.src = originalSrc;
        });
    }

    /* ---------- Restauración del lugar de nacimiento ---------- */
    const lugarSelect = document.getElementById("perfilLugarNacimiento");
    if (lugarSelect) {
        const initialValue = lugarSelect.value;

        modal.addEventListener("hidden.bs.modal", () => {
            lugarSelect.value = initialValue;
            lugarSelect.dispatchEvent(new Event("change", { bubbles: true }));
        });
    }
})();
