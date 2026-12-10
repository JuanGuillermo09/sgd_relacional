
/* =====================================================
   SGD - CONTROL DEL LAYOUT
   ARCHIVO: loyout_base.js

   FUNCIONALIDADES:
   1. Abrir y cerrar sidebar.
   2. Recordar estado en escritorio.
   3. Cerrar al pulsar fuera del sidebar en móviles.
   4. Cerrar al seleccionar una opción del menú.
   5. Cerrar con la tecla Escape.
   6. Adaptación responsive.
   ===================================================== */

(() => {
    "use strict";

    const body = document.body;
    const toggle = document.getElementById("btnToggle");
    const sidebar = document.getElementById("sidebarMenu");

    if (!toggle || !sidebar) return;

    sidebar.querySelectorAll(".submenu-toggle").forEach((submenuToggle) => {
        const submenu = document.getElementById(
            submenuToggle.getAttribute("aria-controls")
        );

        if (!submenu) return;

        if (submenu.querySelector("a.nav-link.active")) {
            submenuToggle.setAttribute("aria-expanded", "true");
            submenu.hidden = false;
        }

        submenuToggle.addEventListener("click", () => {
            const expanded = submenuToggle.getAttribute("aria-expanded") === "true";
            submenuToggle.setAttribute("aria-expanded", String(!expanded));
            submenu.hidden = expanded;
        });
    });

    // Detectar dispositivos móviles.
    const isMobile = () =>
        window.matchMedia("(max-width: 768px)").matches;

    // Actualizar accesibilidad del botón.
    const updateAria = () => {
        const visible = isMobile()
            ? body.classList.contains("menu-open")
            : !body.classList.contains("menu-collapsed");

        toggle.setAttribute("aria-expanded", String(visible));

        toggle.setAttribute(
            "aria-label",
            visible ? "Ocultar menú" : "Mostrar menú"
        );
    };

    // Cerrar sidebar.
    const closeSidebar = () => {
        if (isMobile()) {
            body.classList.remove("menu-open");
        } else {
            body.classList.add("menu-collapsed");
        }

        updateAria();
    };

    // Abrir o cerrar sidebar.
    toggle.addEventListener("click", (event) => {
        event.preventDefault();

        if (isMobile()) {
            body.classList.toggle("menu-open");
        } else {
            body.classList.toggle("menu-collapsed");

            try {
                localStorage.setItem(
                    "sidebar-collapsed",
                    String(body.classList.contains("menu-collapsed"))
                );
            } catch (_error) {}
        }

        updateAria();
    });


    /* =====================================================
       CERRAR AL HACER CLIC FUERA DEL SIDEBAR
       SOLAMENTE EN DISPOSITIVOS MÓVILES.
       ===================================================== */

    document.addEventListener("click", (event) => {

        if (!isMobile()) return;

        if (!body.classList.contains("menu-open")) return;

        const clickDentroSidebar = sidebar.contains(event.target);
        const clickEnBoton = toggle.contains(event.target);

        if (!clickDentroSidebar && !clickEnBoton) {
            closeSidebar();
        }
    });


    /* =====================================================
       CERRAR AL SELECCIONAR UNA OPCIÓN DEL MENÚ.
       NO CIERRA AL DESPLEGAR UN SUBMENÚ.
       ===================================================== */

    sidebar.addEventListener("click", (event) => {

        if (!isMobile()) return;

        const link = event.target.closest("a.nav-link");

        if (!link) return;

        // No cerrar al desplegar Configuración u otros submenús.
        if (link.classList.contains("submenu-toggle")) return;

        const href = link.getAttribute("href");

        // Ignorar enlaces vacíos o que solamente tienen #.
        if (!href || href === "#") return;

        closeSidebar();
    });


    /* =====================================================
       CERRAR AL PRESIONAR ESCAPE.
       ===================================================== */

    document.addEventListener("keydown", (event) => {

        if (event.key === "Escape" && isMobile()) {
            if (body.classList.contains("menu-open")) {
                closeSidebar();
            }
        }
    });


    /* =====================================================
       PERSISTENCIA DEL ESTADO EN ESCRITORIO.
       ===================================================== */

    try {
        if (
            !isMobile() &&
            localStorage.getItem("sidebar-collapsed") === "true"
        ) {
            body.classList.add("menu-collapsed");
        }
    } catch (_error) {}


    /* =====================================================
       COMPORTAMIENTO RESPONSIVE.
       ===================================================== */

    window.addEventListener("resize", () => {

        if (!isMobile()) {
            body.classList.remove("menu-open");
        } else {
            body.classList.remove("menu-collapsed");
        }

        updateAria();
    });

    updateAria();

    const sessionTimeout = Number(body.dataset.sessionTimeoutMs);
    const sessionExpiredUrl = body.dataset.sessionExpiredUrl;
    const sessionActivityUrl = body.dataset.sessionActivityUrl;

    if (sessionTimeout > 0 && sessionExpiredUrl && sessionActivityUrl) {
        let inactivityTimer;
        let lastActivityRequest = 0;
        let expiresAt = Date.now() + sessionTimeout;

        const expireSession = () => {
            window.location.assign(sessionExpiredUrl);
        };

        const recordActivity = () => {
            expiresAt = Date.now() + sessionTimeout;
            window.clearTimeout(inactivityTimer);
            inactivityTimer = window.setTimeout(expireSession, sessionTimeout);

            if (Date.now() - lastActivityRequest < 60_000) return;
            lastActivityRequest = Date.now();

            fetch(sessionActivityUrl, { credentials: "same-origin" })
                .then((response) => {
                    if (response.status === 401) {
                        expireSession();
                    } else if (!response.ok) {
                        console.error("No se pudo renovar la sesión activa.");
                    }
                })
                .catch((error) => {
                    console.error("No se pudo renovar la sesión activa.", error);
                });
        };

        ["pointerdown", "keydown", "touchstart", "scroll"].forEach((eventName) => {
            document.addEventListener(eventName, recordActivity, { passive: true });
        });

        document.addEventListener("visibilitychange", () => {
            if (document.visibilityState === "visible" && Date.now() >= expiresAt) {
                expireSession();
            }
        });

        inactivityTimer = window.setTimeout(expireSession, sessionTimeout);
    }

})();
