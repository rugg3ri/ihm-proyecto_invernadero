import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Detalle de invernadero · Contenedor E3 «Detalle de invernadero» · RF-01, RF-04, RF-05, CU1, CU2
// Se entra desde «Detalles del invernadero» (o tocando la tarjeta) de la Vista general.
// Sin lógica real: las órdenes se «confirman» con un Timer y la bomba falla la primera vez
// para enseñar el error con «Reintentar».
Rectangle {
    id: root
    property string titulo: "Detalle"
    color: Style.fondo

    // ── Un mando (bomba, ventanas, calefacción, mallas) ─────────────────
    // tipo "onoff": Encender/Apagar · tipo "porcentaje": abre el selector 0–100 %
    // El estado lo dice el simulador (encendido / valor). Al pulsar se emite ordenar()
    // y quien usa el mando llama a la orden del simulador.
    component Actuador: Rectangle {
        id: act
        property string nombre
        property string equipo               // nombre que usa el simulador en ordenCumplida / ordenFallida
        property string tipo: "onoff"
        property bool encendido: false       // para los de encender/apagar
        property int valor: 0                // para los de porcentaje
        property int valorPendiente: 0
        property bool enviando: false        // «Orden enviada…» hasta que el equipo responde
        property bool error: false
        property string motivo: ""
        signal ordenar()
        readonly property string estado: encendido ? "Encendida" : "Apagada"
        readonly property string accion: tipo === "porcentaje" ? "Cambiar %" : encendido ? "Apagar" : "Encender"

        Layout.fillWidth: true
        Layout.preferredHeight: Style.panel ? Style.altoBoton : 72
        color: error ? Style.rojoClaro : enviando ? Style.ambarClaro : Estado.manual ? Style.blanco : Style.gris
        border.color: error ? Style.rojo : Style.borde
        radius: Style.radio

        // Al cambiar de invernadero, el aviso de la orden anterior ya no vale
        Connections {
            target: Estado
            function onInvernaderoChanged() { act.error = false; act.enviando = false }
        }

        // Respuesta del equipo (señales del simulador, S3: Connections)
        Connections {
            target: Estado.sim
            function onOrdenCumplida(equipo) {
                if (equipo === act.equipo) act.enviando = false
            }
            function onOrdenFallida(equipo, motivo) {
                if (equipo === act.equipo) { act.enviando = false; act.error = true; act.motivo = motivo }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.margen
            anchors.rightMargin: Style.separacion
            Label {
                text: act.nombre
                font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                Layout.preferredWidth: Style.panel ? 120 : 280
                color: Estado.manual ? Style.texto : Style.textoSec
            }
            Label {
                text: act.enviando ? "⏳ Orden enviada…"
                    : act.error ? "⚠ " + act.motivo
                    : act.tipo === "porcentaje" ? act.valor + " %" : act.estado
                font.pixelSize: act.enviando || act.error ? Style.tamEtiqueta : Style.tamTexto
                font.bold: true
                color: act.error ? Style.rojo : Style.texto
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Button {
                text: act.error ? "↻ Reintentar" : act.accion
                enabled: !act.enviando
                focusPolicy: Qt.NoFocus
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredWidth: Style.panel ? 130 : 180
                Layout.preferredHeight: Style.altoBoton
                opacity: Estado.manual ? 1 : 0.5
                onClicked: {
                    if (!Estado.manual) { aviso.visible = true; return }   // RN: «Pasa a manual»
                    if (act.tipo === "porcentaje") { selector.actuador = act; selector.open(); return }
                    act.error = false
                    act.enviando = true
                    act.ordenar()
                }
            }
        }
    }

    // ── Una válvula de riego (una por sector) ───────────────────────────
    component Valvula: Button {
        id: valv
        property int sector                  // 1, 2 o 3
        property bool abierta: false         // lo dice el simulador
        property bool enviando: false
        Layout.fillWidth: true
        Layout.preferredHeight: Style.altoBoton
        focusPolicy: Qt.NoFocus
        enabled: !enviando
        opacity: Estado.manual ? 1 : 0.5
        font.pixelSize: Style.tamEtiqueta
        text: "S" + sector + " · " + (enviando ? "⏳" : abierta ? "Abierta" : "Cerrada")
        Connections {
            target: Estado
            function onInvernaderoChanged() { valv.enviando = false }
        }
        Connections {
            target: Estado.sim
            function onOrdenCumplida(equipo) {
                if (equipo === "Válvula " + valv.sector) valv.enviando = false
            }
        }
        onClicked: {
            if (!Estado.manual) { aviso.visible = true; return }
            enviando = true
            Estado.sim.ordenValvula(sector, !abierta)
        }
    }


    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.separacion

        // En el panel no hay sitio: el invernadero ya se ve en la fila de arriba (boceto del panel)
        RowLayout {
            visible: !Style.panel
            Button {
                text: "‹ Vista general"
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredHeight: Style.altoBoton
                onClicked: root.StackView.view.pop()
            }
            Label {
                text: "Invernadero " + Estado.nombres[Estado.invernadero - 1].substring(5)   // RN-1: nombre y cultivo
                font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto
                Layout.leftMargin: Style.margen
            }
        }

        // Helada: qué pasa y qué hacer (acción recomendada, CU2)
        Rectangle {
            visible: Estado.heladaAqui
            Layout.fillWidth: true
            Layout.preferredHeight: Style.panel ? 52 : 64
            color: Style.rojoClaro
            border.color: Style.rojo
            border.width: 2
            radius: Style.radio
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.margen
                anchors.rightMargin: Style.margen
                Label {
                    text: "⚠ HELADA"
                    color: Style.rojo
                    font.pixelSize: Style.tamTexto
                    font.bold: true
                }
                Label {
                    Layout.fillWidth: true
                    Layout.leftMargin: Style.separacion
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    text: "Acción recomendada: cierra las ventanas y enciende la calefacción."
                    color: Style.texto
                    font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                    font.bold: true
                }
            }
        }

        // El contenido se desplaza si no cabe (en el panel, los mandos)
        Flickable {
            id: desplazable
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: contenido.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: desplazable.contentHeight > desplazable.height ? ScrollBar.AlwaysOn : ScrollBar.AsNeeded; width: 16 }

            RowLayout {
                id: contenido
                width: desplazable.width - (Style.panel ? 20 : 0)
                spacing: Style.margen

                // ── Izquierda: sensores ──────────────────────────────
                ColumnLayout {
                    Layout.preferredWidth: Style.panel ? 360 : 600
                    Layout.maximumWidth: Style.panel ? 360 : 600
                    Layout.alignment: Qt.AlignTop
                    spacing: Style.separacion

                    Tarjeta {
                        Layout.fillWidth: true
                        titulo: "Sensores"

                        // Temperatura interior, la más grande (HTA 2.2). Con helada, en rojo y con su umbral.
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Estado.heladaAqui || Style.panel ? 84 : 48
                            color: Estado.heladaAqui ? Style.rojoClaro : Style.blanco
                            border.color: Estado.heladaAqui ? Style.rojo : Style.blanco
                            border.width: 2
                            radius: Style.radio
                            ColumnLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Style.separacion
                                anchors.rightMargin: Style.separacion
                                spacing: 0
                                RowLayout {
                                    Layout.fillWidth: true
                                    Label { text: "Interior"; font.pixelSize: Style.tamTexto; font.bold: true; Layout.fillWidth: true }
                                    Label {
                                        text: Estado.tInterior
                                        font.pixelSize: Style.tamValor; font.bold: true
                                        color: Estado.heladaAqui ? Style.rojo : Style.texto
                                    }
                                    Label {
                                        visible: !Style.panel
                                        text: Estado.tendencia
                                        font.pixelSize: Style.tamEtiqueta
                                        color: Estado.heladaAqui ? Style.rojo : Style.textoSec
                                        Layout.leftMargin: Style.separacion
                                    }
                                }
                                Label {
                                    visible: Estado.heladaAqui || Style.panel
                                    // en el panel la tendencia va en esta segunda línea (no cabe al lado)
                                    text: Estado.heladaAqui ? (Style.panel ? "⚠ Menos de " + Estado.umbralHelada + " °C" : "⚠ Por debajo del umbral de helada: " + Estado.umbralHelada + " °C")
                                                            : Estado.tendencia
                                    font.pixelSize: Style.tamEtiqueta
                                    font.bold: Estado.heladaAqui
                                    color: Estado.heladaAqui ? Style.rojo : Style.textoSec
                                }
                            }
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: Style.margen
                            Layout.leftMargin: Style.separacion
                            Label { text: "Exterior"; font.pixelSize: Style.tamEtiqueta }
                            Label { text: Estado.tExterior; font.pixelSize: Style.tamTexto }
                            Label { text: "Humedad aire"; font.pixelSize: Style.tamEtiqueta }
                            Label { text: Estado.hAire; font.pixelSize: Style.tamTexto }
                            Label { text: "Radiación"; font.pixelSize: Style.tamEtiqueta }
                            Label { text: Estado.radiacion; font.pixelSize: Style.tamTexto }
                        }
                    }

                    Tarjeta {
                        Layout.fillWidth: true
                        titulo: "Humedad del suelo"
                        Repeater {
                            // los 3 sectores, del simulador
                            model: [Estado.sim.humedadSuelo1, Estado.sim.humedadSuelo2, Estado.sim.humedadSuelo3]
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Style.altoBoton
                                border.color: Style.borde
                                radius: Style.radio
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Style.separacion
                                    anchors.rightMargin: Style.separacion
                                    Label { text: (Style.panel ? "S" : "Sector ") + (index + 1); font.pixelSize: Style.tamTexto; Layout.fillWidth: true }
                                    Label { text: Math.round(modelData) + " %"; font.pixelSize: Style.tamTexto; font.bold: true }
                                    // lo normal va en gris: el color se reserva para lo anormal (ISA-101)
                                    Label {
                                        text: modelData < 30 ? "⚠ Seco" : "✓ Normal"
                                        color: modelData < 30 ? Style.ambar : Style.textoSec
                                        font.bold: modelData < 30
                                        font.pixelSize: Style.tamEtiqueta
                                        Layout.leftMargin: Style.margen
                                    }
                                }
                            }
                        }
                    }
                }

                // ── Derecha: modo y actuadores ───────────────────────
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spacing: Style.separacion

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        BotonSeleccion {
                            text: "⟳ Automático"
                            Layout.fillWidth: true
                            Layout.preferredHeight: Style.altoBoton
                            font.pixelSize: Style.tamTexto
                            seleccionado: !Estado.manual
                            onClicked: if (Estado.manual) dialogoModo.open()
                        }
                        BotonSeleccion {
                            text: "✋ Manual"
                            Layout.fillWidth: true
                            Layout.preferredHeight: Style.altoBoton
                            font.pixelSize: Style.tamTexto
                            seleccionado: Estado.manual
                            onClicked: if (!Estado.manual) dialogoModo.open()
                        }
                    }

                    // Siempre a la vista: qué pasa con los mandos en cada modo
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: Estado.manual ? "✋ En manual los mandos se accionan al momento. Las alarmas siguen activas."
                                            : "⟳ En automático los mandos están bloqueados (en gris). Pasa a manual para usarlos."
                        font.pixelSize: Style.tamEtiqueta
                        color: Style.textoSec
                    }

                    Actuador {
                        nombre: "Bomba"; equipo: "Bomba"
                        encendido: Estado.sim.bomba
                        onOrdenar: Estado.sim.ordenBomba(!encendido)
                    }

                    // Una válvula por sector
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Style.panel ? Style.altoBoton : 72
                        color: Estado.manual ? Style.blanco : Style.gris
                        border.color: Style.borde
                        radius: Style.radio
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.margen
                            anchors.rightMargin: Style.separacion
                            spacing: 6
                            Label {
                                text: "Válvulas"
                                font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                                Layout.preferredWidth: Style.panel ? 80 : 280
                                color: Estado.manual ? Style.texto : Style.textoSec
                            }
                            Valvula { sector: 1; abierta: Estado.sim.valvula1 }
                            Valvula { sector: 2; abierta: Estado.sim.valvula2 }
                            Valvula { sector: 3; abierta: Estado.sim.valvula3 }
                        }
                    }

                    Actuador {
                        nombre: "Ventanas"; equipo: "Ventanas"; tipo: "porcentaje"
                        valor: Estado.sim.ventanas
                        onOrdenar: Estado.sim.ordenVentanas(valorPendiente)
                    }
                    Actuador {
                        nombre: "Calefacción"; equipo: "Calefacción"
                        encendido: Estado.sim.calefaccion
                        onOrdenar: Estado.sim.ordenCalefaccion(!encendido)
                    }
                    Actuador {
                        nombre: "Mallas de sombra"; equipo: "Mallas"; tipo: "porcentaje"
                        valor: Estado.sim.mallas
                        onOrdenar: Estado.sim.ordenMallas(valorPendiente)
                    }

                    // Aviso al tocar un mando en automático
                    Rectangle {
                        id: aviso
                        visible: false
                        Layout.fillWidth: true
                        Layout.preferredHeight: Style.altoBoton + 8
                        color: Style.ambar
                        radius: Style.radio
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.margen
                            anchors.rightMargin: Style.separacion
                            Label { text: "En automático los mandos no se accionan."; color: Style.blanco; font.pixelSize: Style.tamEtiqueta; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Button { text: "Pasar a manual"; font.pixelSize: Style.tamEtiqueta; Layout.preferredHeight: Style.altoBoton; onClicked: { aviso.visible = false; dialogoModo.open() } }
                        }
                    }
                }
            }
        }
    }

    // Selector de porcentaje para ventanas y mallas: dos toques («Cambiar %» y el valor)
    Popup {
        id: selector
        property var actuador: null
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        padding: Style.margen
        background: Rectangle { color: Style.blanco; border.color: Style.borde; radius: Style.radio }

        ColumnLayout {
            spacing: Style.separacion
            Label {
                text: selector.actuador ? selector.actuador.nombre + " · ahora " + selector.actuador.valor + " %" : ""
                font.pixelSize: Style.tamTitulo
                font.bold: true
            }
            Label {
                visible: selector.actuador !== null && selector.actuador.nombre === "Ventanas" && Estado.heladaAqui
                text: "⚠ Helada activa: abrir las ventanas pedirá confirmación"
                color: Style.rojo
                font.pixelSize: Style.tamEtiqueta
                font.bold: true
            }
            GridLayout {
                columns: 3
                rowSpacing: Style.separacion
                columnSpacing: Style.separacion
                Repeater {
                    model: [0, 20, 40, 60, 80, 100]
                    BotonSeleccion {
                        text: modelData + " %"
                        font.pixelSize: Style.tamValor
                        Layout.preferredWidth: 150
                        Layout.preferredHeight: 72
                        seleccionado: selector.actuador !== null && selector.actuador.valor === modelData
                        onClicked: {
                            var act = selector.actuador
                            selector.close()
                            act.valorPendiente = modelData
                            // Abrir ventanas con helada → confirmar antes (RF-04, CU2)
                            if (act.nombre === "Ventanas" && Estado.heladaAqui && modelData > act.valor) {
                                confirmarVentanas.actuador = act
                                confirmarVentanas.open()
                            }
                            else if (modelData !== act.valor) { act.enviando = true; act.ordenar() }
                        }
                    }
                }
            }
            Button {
                text: "Cancelar"
                font.pixelSize: Style.tamTexto
                Layout.alignment: Qt.AlignRight
                Layout.preferredWidth: 180
                Layout.preferredHeight: Style.altoBoton
                onClicked: selector.close()
            }
        }
    }

    Confirmacion {
        id: confirmarVentanas
        property var actuador: null
        title: "¿Abrir ventanas con helada?"
        texto: "Hay una alarma de helada en el invernadero " + Estado.invernadero + " (" + Estado.tInterior + "). Abrir las ventanas al "
               + (actuador ? actuador.valorPendiente : 0) + " % hará bajar más la temperatura."
        textoAceptar: "Abrir igualmente"
        peligro: true
        onAccepted: { actuador.enviando = true; actuador.ordenar() }
    }

    // Cambio de modo con confirmación (RF-05)
    Confirmacion {
        id: dialogoModo
        title: Estado.manual ? "¿Volver a automático?" : "¿Pasar a modo manual?"
        texto: Estado.manual ? "La programación vuelve a aplicarse en el " + Estado.nombres[Estado.invernadero - 1] + "."
                             : "La programación deja de aplicarse en el " + Estado.nombres[Estado.invernadero - 1] + ". Las alarmas siguen activas."
        textoAceptar: Estado.manual ? "Volver a automático" : "Pasar a manual"
        onAccepted: {
            Estado.sim.ponerManual(!Estado.manual)
            aviso.visible = false
        }
    }
}
