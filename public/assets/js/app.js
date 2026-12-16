$(document).ready(function () {

    // ================================================================
    // FUNCIONES AUXILIARES
    // ================================================================
    // Formatea números con coma decimal (es-CR) y un decimal como máximo.
    function formato(numero) {
        return (Math.round(numero * 10) / 10).toLocaleString("es-CR", { maximumFractionDigits: 1 });
    }

    // Quita tildes y pasa a minúsculas para comparar textos sin importar cómo se escriban.
    function normalizar(texto) {
        return texto.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
    }

    // ================================================================
    // 1. MENÚ DEL NAVBAR EN PANTALLAS PEQUEÑAS
    // ================================================================
    $("[data-nav-toggle]").on("click", function () {
        const boton = $(this);
        // aria-controls indica el id del menú que abre este botón.
        const menu = $("#" + boton.attr("aria-controls"));
        const abierto = boton.attr("aria-expanded") === "true";

        boton.attr("aria-expanded", String(!abierto));
        boton.attr("aria-label", abierto ? "Abrir menú" : "Cerrar menú");
        // toggleClass con un segundo parámetro agrega (true) o quita (false) la clase.
        menu.toggleClass("navbar__menu--abierto", !abierto);
    });

    // ================================================================
    // 2. MENSAJES QUE SE PUEDEN CERRAR
    // ================================================================
    //ACTUALIZACIÓN: Se guarda como función para usarla también con los avisos del AJAX (sección 20).
    function hacerCerrable(alerta) {
        // Se crea el botón de cerrar y se coloca al inicio de la alerta.
        const boton = $("<button></button>")
            .attr({ type: "button", "aria-label": "Cerrar mensaje" })
            .addClass("alerta__cerrar")
            .text("×");

        boton.on("click", function () {
            // fadeOut oculta la alerta poco a poco y después se elimina del documento.
            alerta.fadeOut(200, function () {
                $(this).remove();
            });
        });

        alerta.prepend(boton);
    }

    $("[data-cerrable]").each(function () {
        hacerCerrable($(this));
    });

    // ================================================================
    // 3. CONFIRMACIÓN ANTES DE ACCIONES DESTRUCTIVAS
    // ================================================================
    $("form[data-confirmar]").on("submit", function (evento) {
        // Si la persona cancela, preventDefault() detiene el envío del formulario.
        if (!window.confirm($(this).attr("data-confirmar"))) {
            evento.preventDefault();
        }
    });

    // ================================================================
    // 4. VALIDACIÓN EN EL CLIENTE CON MENSAJES EN ESPAÑOL
    // ================================================================
    // Devuelve el mensaje de error según la regla HTML que no se cumple.
    function mensajeDe(campo) {
        const v = campo.validity;
        const etiqueta = campo.labels && campo.labels[0]
            ? $(campo.labels[0]).text().replace("*", "").trim()
            : "Este campo";

        if (v.valueMissing) return campo.type === "radio" ? "Seleccione una opción." : "«" + etiqueta + "» es obligatorio.";
        if (v.typeMismatch && campo.type === "email") return "Escriba un correo válido, p. ej. nombre@correo.com.";
        if (v.tooShort) return "Escriba al menos " + campo.minLength + " caracteres.";
        if (v.tooLong) return "Use como máximo " + campo.maxLength + " caracteres.";
        if (v.rangeUnderflow) return "El valor mínimo es " + campo.min + ".";
        if (v.rangeOverflow) return "El valor máximo es " + campo.max + ".";
        if (v.stepMismatch) return "Revise los decimales del valor.";
        if (v.badInput) return "Escriba un número válido.";
        if (v.patternMismatch) {
            if (campo.type === "password") return "Use al menos 8 caracteres, con letras y números.";
            if (campo.type === "tel") return "Use solo números, espacios, + y guiones (mínimo 8).";
            return "El formato no es válido.";
        }
        return campo.validationMessage;
    }

    // Reglas que HTML no tiene: confirmar contraseña y azúcares menores que carbohidratos.
    function reglasExtra(campo) {
        const $campo = $(campo);
        campo.setCustomValidity("");

        if ($campo.attr("data-igual-a")) {
            const otro = $("#" + $campo.attr("data-igual-a"));
            if (otro.length && $campo.val() !== otro.val()) {
                campo.setCustomValidity("Las contraseñas no coinciden.");
            }
        }

        if ($campo.attr("data-max-de")) {
            const referencia = $("#" + $campo.attr("data-max-de"));
            if (referencia.length && $campo.val() !== "" && referencia.val() !== ""
                && Number($campo.val()) > Number(referencia.val())) {
                campo.setCustomValidity("Los azúcares no pueden superar los carbohidratos.");
            }
        }
    }

    // Muestra el mensaje debajo del campo o lo quita si el campo ya es válido.
    function mostrarError(campo, mensaje) {
        const $campo = $(campo);
        let contenedor = $campo.closest(".campo");
        if (!contenedor.length) contenedor = $campo.parent();
        let nodo = contenedor.children(".campo__error");

        if (!mensaje) {
            $campo.removeClass("campo__control--error").removeAttr("aria-invalid");
            nodo.remove();
            return;
        }

        if (!nodo.length) {
            nodo = $("<span></span>")
                .addClass("campo__error")
                .attr("id", (campo.id || campo.name.replace(/\W/g, "")) + "-error");
            contenedor.append(nodo);
        }

        // .text() trata el mensaje como texto, no como código HTML.
        nodo.text(mensaje);
        $campo.addClass("campo__control--error").attr({
            "aria-invalid": "true",
            "aria-describedby": nodo.attr("id")
        });
    }

    // Revisa un campo y devuelve true si es válido.
    function revisar(campo) {
        reglasExtra(campo);
        mostrarError(campo, campo.checkValidity() ? "" : mensajeDe(campo));
        return campo.validity.valid;
    }

    $("form[data-validar]").each(function () {
        const form = $(this);
        // Se desactivan las burbujas del navegador para usar los mensajes propios.
        form.attr("novalidate", "");

        form.on("submit", function (evento) {
            const invalidos = form.find("input, select, textarea").filter(function () {
                return this.willValidate && !revisar(this);
            });

            if (invalidos.length) {
                evento.preventDefault();
                invalidos.first().trigger("focus");
            }
        });

        // Mientras se escribe, solo se vuelve a revisar el campo que ya tenía error.
        form.on("input", ".campo__control--error", function () {
            revisar(this);
        });

        // Al salir de un campo con contenido, se revisa.
        form.on("focusout", ".campo__control", function () {
            if ($(this).val() !== "") revisar(this);
        });
    });

    $("#form-recuperacion").on("submit", function (evento) {
        if (evento.isDefaultPrevented()) return;
        evento.preventDefault();

        const form = $(this);
        const boton = form.find('button[type="submit"]');
        const aviso = $("#resultado-recuperacion");
        if (boton.prop("disabled")) return;

        boton.prop("disabled", true);
        aviso.prop("hidden", true).removeClass("alerta--exito alerta--error");
        $.ajax({
            url: form.attr("action"),
            method: "POST",
            data: form.serialize(),
            dataType: "json",
            timeout: 15000
        }).done(function (datos) {
            aviso.text(datos.mensaje).addClass("alerta--exito").prop("hidden", false);
        }).fail(function (respuesta) {
            const mensaje = respuesta.responseJSON?.mensaje || "No se pudo procesar la solicitud.";
            aviso.text(mensaje).addClass("alerta--error").prop("hidden", false);
        }).always(function () {
            boton.prop("disabled", false);
        });
    });

    // ================================================================
    // 5. CONTADOR DE CARACTERES EN TEXTAREAS
    // ================================================================
    $("textarea[data-contador][maxlength]").each(function () {
        const area = $(this);
        const salida = $("<span></span>").addClass("campo__ayuda").attr("aria-live", "polite");

        // after() inserta el contador justo debajo del textarea.
        area.after(salida);

        function actualizar() {
            salida.text(area.val().length + " / " + area.attr("maxlength"));
        }

        area.on("input", actualizar);
        actualizar();
    });

    // ================================================================
    // 6. MOSTRAR U OCULTAR LA CONTRASEÑA
    // ================================================================
    $("[data-ver-clave]").on("change", function () {
        const campo = $("#" + $(this).attr("data-ver-clave"));
        // prop() cambia la propiedad type del campo: text muestra la clave, password la oculta.
        campo.prop("type", this.checked ? "text" : "password");
    });

    // ================================================================
    // 7. REGISTRO: SECCIONES SEGÚN EL TIPO DE CONDICIÓN
    // ================================================================
    const radiosCondicion = $("input[data-condicion]");

    if (radiosCondicion.length) {
        const aplicarCondicion = function () {
            const elegido = radiosCondicion.filter(":checked").val() || "";

            $("[data-mostrar-si]").each(function () {
                const bloque = $(this);
                const visible = bloque.attr("data-mostrar-si").split(" ").includes(elegido);

                // toggle() muestra u oculta el bloque, igual que show() y hide().
                bloque.toggle(visible);
                // Los campos ocultos se deshabilitan para que no se envíen ni se validen.
                bloque.find("input").prop("disabled", !visible);
            });
        };

        radiosCondicion.on("change", aplicarCondicion);
        aplicarCondicion();
    }

    // ================================================================
    // 8. CHIPS: MARCA VISUALMENTE LA CASILLA SELECCIONADA
    // ================================================================
    $('label.chip input[type="checkbox"]').on("change", function () {
        $(this).closest(".chip").toggleClass("chip--activo", this.checked);
    });

    // ================================================================
    // 9. RECETAS: AGREGAR Y QUITAR FILAS DE INGREDIENTES
    // ================================================================
    const contenedorFilas = $("[data-filas]").first();
    const botonAgregarFila = $("[data-agregar-fila]").first();

    if (contenedorFilas.length && botonAgregarFila.length) {
        botonAgregarFila.on("click", function () {
            // clone() copia la primera fila; después se limpian sus valores.
            // selectedIndex = 0 deja cada lista en su primera opción (ingrediente y unidad).
            const nueva = contenedorFilas.find("[data-fila]").first().clone();
            nueva.find("select").prop("selectedIndex", 0);
            nueva.find("input").val("");

            contenedorFilas.append(nueva);
            nueva.find("select").first().trigger("focus");
        });

        // Evento delegado: también funciona con las filas que se agregan después.
        contenedorFilas.on("click", "[data-quitar-fila]", function () {
            const filas = contenedorFilas.find("[data-fila]");

            if (filas.length === 1) {
                filas.find("select").prop("selectedIndex", 0);
                filas.find("input").val("");
            } else {
                $(this).closest("[data-fila]").remove();
            }
        });
    }

    // ================================================================
    // 10. PRODUCTO: RECALCULAR NUTRIENTES PARA OTRA CANTIDAD
    // ================================================================
    $("[data-calculadora]").each(function () {
        const caja = $(this);
        const porcion = Number(caja.attr("data-porcion"));
        const celdas = caja.find("[data-valor]");

        caja.find("[data-cantidad]").on("input", function () {
            const cantidad = Number($(this).val());
            if (!cantidad || cantidad < 0 || !porcion) return;

            celdas.each(function () {
                const celda = $(this);
                const valor = Number(celda.attr("data-valor")) * cantidad / porcion;
                celda.text(formato(valor) + " " + celda.attr("data-unidad"));
            });
        });
    });

    // ================================================================
    // 11. RECETA: VISTA PREVIA DE NUTRIENTES POR PORCIÓN
    // ================================================================
    const salidaPorcion = $("[data-por-porcion]").first();

    if (salidaPorcion.length) {
        const formReceta = salidaPorcion.closest("form");

        const calcularPorcion = function () {
            const porciones = Number(formReceta.find("#porciones").val());
            const carbos = Number(formReceta.find("#carbohidratos").val());
            const azucar = Number(formReceta.find("#azucares").val());

            if (porciones > 0 && (carbos || azucar)) {
                salidaPorcion.text("Vista previa: " + formato(carbos / porciones) + " g de carbohidratos y "
                    + formato(azucar / porciones) + " g de azúcares por porción.");
            } else {
                salidaPorcion.text("");
            }
        };

        formReceta.on("input", calcularPorcion);
        calcularPorcion();
    }

    // ================================================================
    // 12. PERFIL NUTRICIONAL: BARRA DESLIZANTE SINCRONIZADA CON EL NÚMERO
    // ================================================================
    $('input[type="range"][data-sincroniza]').each(function () {
        const barra = $(this);
        const numero = $("#" + barra.attr("data-sincroniza"));

        barra.on("input", function () {
            numero.val(barra.val());
        });

        numero.on("input", function () {
            if (numero.val() !== "") barra.val(numero.val());
        });
    });

    // ================================================================
    // 13. FILTRO INSTANTÁNEO DE FILAS O BLOQUES
    // ================================================================
    $("[data-filtrar]").each(function () {
        const entrada = $(this);
        const destino = $("#" + entrada.attr("data-filtrar"));
        if (!destino.length) return;

        const elementos = destino.find("[data-filtrable]");
        const aviso = destino.find("#sin-coincidencias");
        const contador = $("#" + entrada.attr("data-contador"));
        const limpiar = $("#" + entrada.attr("data-limpiar"));

        function actualizar() {
            const busqueda = normalizar(entrada.val().trim());
            let visibles = 0;

            elementos.each(function () {
                const oculto = busqueda !== "" && !normalizar($(this).text()).includes(busqueda);
                $(this).toggle(!oculto);
                if (!oculto) visibles++;
            });

            aviso.toggle(busqueda !== "" && elementos.length > 0 && visibles === 0);
            contador.text("Mostrando " + visibles + " de " + elementos.length + " sustituciones.");
            limpiar.prop("disabled", entrada.val() === "");
        }

        entrada.on("input", actualizar);

        limpiar.on("click", function () {
            entrada.val("");
            actualizar();
            entrada.trigger("focus");
        });

        actualizar();
    });

    // ================================================================
    // 14. PANEL DE FILTROS COLAPSABLE EN MÓVILES
    // ================================================================
    $("[data-alternar]").each(function () {
        const boton = $(this);
        const panel = $("#" + boton.attr("data-alternar"));
        if (!panel.length) return;

        // matchMedia indica si la pantalla mide 900 px o menos.
        const movil = window.matchMedia("(max-width: 900px)");

        function aplicar() {
            panel.toggleClass("filtros--colapsado", movil.matches && boton.attr("aria-expanded") !== "true");
        }

        boton.on("click", function () {
            const abierto = boton.attr("aria-expanded") === "true";
            boton.attr("aria-expanded", String(!abierto));
            boton.text(abierto ? "Mostrar filtros" : "Ocultar filtros");
            aplicar();
        });

        movil.addEventListener("change", aplicar);
        aplicar();
    });

    // ================================================================
    // 15. ENVIAR EL FORMULARIO AL CAMBIAR EL ORDEN
    // ================================================================
    $("select[data-autoenviar]").on("change", function () {
        // this.form es el formulario que contiene el select.
        this.form.submit();
    });

    // ================================================================
    // 16. MODAL (MODERACIÓN: RECHAZAR APORTE CON MOTIVO)
    // ================================================================
    let botonAnterior = null;

    function cerrarModal(modal) {
        $(modal).removeClass("modal--abierto");
        // Al cerrar, el foco vuelve al botón que abrió el modal.
        if (botonAnterior) botonAnterior.trigger("focus");
    }

    $("[data-abrir-modal]").on("click", function () {
        const boton = $(this);
        const modal = $("#" + boton.attr("data-abrir-modal"));
        if (!modal.length) return;

        botonAnterior = boton;
        // Se copian al modal el id y el título del aporte del botón presionado.
        modal.find("[data-modal-id]").val(boton.attr("data-aporte") || "");
        modal.find("[data-modal-titulo]").text(boton.attr("data-titulo") || "");
        modal.addClass("modal--abierto");
        modal.find('textarea, input:not([type="hidden"]), button').first().trigger("focus");
    });

    $(".modal").on("click", function (evento) {
        // Se cierra al hacer clic en el fondo o en un botón con data-cerrar-modal.
        if (evento.target === this || $(evento.target).closest("[data-cerrar-modal]").length) {
            cerrarModal(this);
        }
    });

    $(document).on("keydown", function (evento) {
        if (evento.key === "Escape") {
            $(".modal--abierto").each(function () {
                cerrarModal(this);
            });
        }
    });

    // ================================================================
    // 17. IMPRIMIR LA LISTA DE COMPRAS
    // ================================================================
    $("[data-imprimir]").on("click", function () {
        window.print();
    });

    // ================================================================
    // 18. UBICACIÓN: DISTRITOS SEGÚN LA PROVINCIA ELEGIDA
    // ================================================================
    $("select[data-distritos-de]").each(function () {
        const distritos = $(this);
        const provincia = $("#" + distritos.attr("data-distritos-de"));

        function filtrarDistritos() {
            const elegida = provincia.val();

            // Cada opción guarda su provincia en data-provincia; las de otras provincias se ocultan.
            distritos.find("option[data-provincia]").each(function () {
                const coincide = $(this).attr("data-provincia") === elegida;
                $(this).prop("hidden", !coincide).prop("disabled", !coincide);
            });

            // Si el distrito marcado no es de la provincia, se vuelve a "Seleccione…".
            if (distritos.find("option:selected").prop("disabled")) {
                distritos.val("");
            }
            distritos.prop("disabled", elegida === "");
        }

        provincia.on("change", filtrarDistritos);
        filtrarDistritos();
    });

    // ================================================================
    // 19. PRODUCTO: PRECIO SOLO EN LOS COMERCIOS MARCADOS
    // ================================================================
    $("input[data-precio-tienda]").on("change", function () {
        const precio = $("#" + $(this).attr("data-precio-tienda"));

        // prop("disabled") habilita el precio al marcar el comercio; al desmarcarlo se limpia.
        precio.prop("disabled", !this.checked);
        if (!this.checked) precio.val("");
    });

    // ================================================================
    // 20. ENVÍO DE FORMULARIOS SIN RECARGAR (AJAX)
    // ================================================================
    const zonaAvisos = $("<div></div>").addClass("contenedor").attr("aria-live", "polite");
    $("main").first().prepend(zonaAvisos);

    function mostrarAviso(texto, tipo) {
        const clases = { ok: "exito", info: "info", error: "error" };
        const alerta = $("<div></div>")
            .addClass("alerta alerta--" + (clases[tipo] || "info"))
            .attr("role", "status")
            .text(texto); // .text() evita que el mensaje se interprete como HTML.
        hacerCerrable(alerta);
        zonaAvisos.empty().append(alerta);
    }

    function aplicarAlternar(form, activo) {
        const boton = form.find('button[type="submit"]');
        boton.attr("aria-pressed", activo ? "true" : "false")
            .text(activo ? boton.attr("data-texto-activo") : boton.attr("data-texto-inactivo"))
            .removeClass(boton.attr("data-clase-activo") + " " + boton.attr("data-clase-inactivo"))
            .addClass(activo ? boton.attr("data-clase-activo") : boton.attr("data-clase-inactivo"));
        const fila = form.closest("[data-ajax-fila]");
        fila.toggleClass(fila.attr("data-ajax-fila"), activo);
    }

    function aplicarQuitar(form) {
        const item = form.closest("[data-ajax-item]");
        const grupo = item.closest("[data-ajax-grupo]");
        item.remove();
        const restantes = grupo.find("[data-ajax-item]").length;
        grupo.find("[data-ajax-total]").text(restantes);
        grupo.find("[data-ajax-vacio]").prop("hidden", restantes > 0);
    }

    $(document).on("submit", "form[data-ajax]", function (evento) {
        // Si otra sección ya detuvo el envío (confirmación cancelada o validación con errores), no se hace nada.
        if (evento.isDefaultPrevented()) return;
        evento.preventDefault();

        const form = $(this);
        const boton = form.find('button[type="submit"]');
        if (boton.prop("disabled")) return; // Evita el doble clic.
        boton.prop("disabled", true);

        $.ajax({
            url: form.attr("action"),
            method: "POST",
            data: form.serialize(),
            dataType: "json",
            timeout: 15000
        }).done(function (datos) {
            if (form.is("[data-ajax-alternar]")) aplicarAlternar(form, datos.activo === true);
            if (form.is("[data-ajax-quitar]")) aplicarQuitar(form);
            if (datos.mensaje) mostrarAviso(datos.mensaje, datos.tipo);
        }).fail(function (respuesta) {
            const mensaje = respuesta.responseJSON && respuesta.responseJSON.mensaje;
            if (mensaje) {
                // Error controlado por el servidor (403, 404, 422…): se muestra sin recargar.
                mostrarAviso(mensaje, "error");
            } else {
                /** Sin JSON (sesión vencida, red, error inesperado): envío tradicional. */
                /** form[0].submit() no vuelve a disparar este evento, así que no hay ciclo. */
                form[0].submit();
            }
        }).always(function () {
            boton.prop("disabled", false);
        });
    });

});
