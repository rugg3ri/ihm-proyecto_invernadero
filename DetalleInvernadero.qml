import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Detalle de invernadero · Contenedor E3 «Detalle de invernadero» · RF-01, RF-04, RF-05, CU1, CU2
// Se entra desde «Ver invernadero» (o tocando la tarjeta) de la Vista general.
// Sin lógica real: las órdenes se «confirman» con un Timer y la bomba falla la primera vez
// para enseñar el error con «Reintentar».
Rectangle {
    id: root
    property string titulo: "Detalle"
    color: Style.fondo

    // ── Un mando (bomba, ventanas, calefacción, mallas) ─────────────────
    // tipo "onoff": Encender/Apagar o Abrir/Cerrar · tipo "porcentaje": abre el selector 0–100 %
    component Actuador: Rectangle {
        id: act
        property string nombre
        property string tipo: "onoff"
        property string estado: ""           // "Apagada", "Encendida", "Abierta", "Cerrada"
        property int valor: 0                // para los de porcentaje
        property int valorPendiente: 0
        property bool enviando: false        // «Orden enviada…» hasta que el equipo responde
        property bool error: false
        property bool fallaPrimera: false    // para enseñar el error una vez
        readonly property string contrario: estado === "Encendida" ? "Apagada" : estado === "Apagada" ? "Encendida"
                                          : estado === "Abierta" ? "Cerrada" : "Abierta"
        readonly property string accion: tipo === "porcentaje" ? "Cambiar %"
                                       : estado === "Encendida" ? "Apagar" : estado === "Apagada" ? "Encender"
                                       : estado === "Abierta" ? "Cerrar" : "Abrir"

        Layout.fillWidth: true
        Layout.preferredHeight: Style.panel ? Style.altoBoton : 72
        color: error ? Style.rojoClaro : enviando ? Style.ambarClaro : Estado.manual ? Style.blanco : Style.gris
        border.color: error ? Style.rojo : Style.borde
        radius: Style.radio

        // El equipo «responde» al segundo y medio
        Timer {
            interval: 1500
            running: act.enviando
            onTriggered: {
                act.enviando = false
                if (act.fallaPrimera) { act.fallaPrimera = false; act.error = true }
                else if (act.tipo === "porcentaje") act.valor = act.valorPendiente
                else act.estado = act.contrario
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
                    : act.error ? "⚠ Sin respuesta"
                    : act.tipo === "porcentaje" ? act.valor + " %" : act.estado
                font.pixelSize: act.enviando || act.error ? Style.tamEtiqueta : Style.tamTexto
                font.bold: true
                color: act.error ? Style.rojo : Style.texto
                Layout.fillWidth: true
            }
            Button {
                text: act.error ? "↻ Reintentar" : act.accion
                enabled: !act.enviando
                focusPolicy: Qt.NoFocus
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredWidth: Style.panel ? 130 : 180
                Layout.preferredHeight: Style.altoBoton - 8
                opacity: Estado.manual ? 1 : 0.5
                onClicked: {
                    if (!Estado.manual) { aviso.visible = true; return }   // RN: «Pasa a manual»
                    if (act.error) { act.error = false; act.enviando = true; return }
                    if (act.tipo === "porcentaje") { selector.actuador = act; selector.open(); return }
                    act.enviando = true
                }
            }
        }
    }

    // ── Una válvula de riego (una por sector) ───────────────────────────
    component Valvula: Button {
        id: valv
        property string sector
        property bool abierta: false
        property bool enviando: false
        Layout.fillWidth: true
        Layout.preferredHeight: Style.altoBoton - 8
        focusPolicy: Qt.NoFocus
        enabled: !enviando
        opacity: Estado.manual ? 1 : 0.5
        font.pixelSize: Style.panel ? 16 : Style.tamEtiqueta
        text: sector + " · " + (enviando ? "⏳" : abierta ? "Abierta" : "Cerrada")
        Timer { interval: 1500; running: valv.enviando; onTriggered: { valv.enviando = false; valv.abierta = !valv.abierta } }
        onClicked: {
            if (!Estado.manual) { aviso.visible = true; return }
            enviando = true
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
                    text: "⚠ HELADA" + (Estado.alarma === 2 ? " (reconocida)" : "")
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
                                    Label { text: "Interior"; font.pixelSize: Style.tamTexto; font.bold: true; Layout.fillWidth: true }
                                    Label {
                                        text: Estado.heladaAqui ? "4,8 °C" : Estado.invernadero === 2 ? "6,2 °C" : "21,4 °C"
                                        font.pixelSize: Style.tamValor; font.bold: true
                                        color: Estado.heladaAqui ? Style.rojo : Style.texto
                                    }
                                    Label {
                                        visible: !Style.panel
                                        text: Estado.heladaAqui ? "↓ Bajando" : Estado.invernadero === 2 ? "↑ Subiendo" : "→ Estable"   // tendencia
                                        font.pixelSize: Style.tamEtiqueta
                                        color: Estado.heladaAqui ? Style.rojo : Style.textoSec
                                        Layout.leftMargin: Style.separacion
                                    }
                                }
                                Label {
                                    visible: Estado.heladaAqui || Style.panel
                                    // en el panel la tendencia va en esta segunda línea (no cabe al lado)
                                    text: Estado.heladaAqui ? (Style.panel ? "↓ Bajando · umbral 5 °C" : "⚠ Por debajo del umbral de helada: 5 °C")
                                                            : Estado.invernadero === 2 ? "↑ Subiendo" : "→ Estable"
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
                            Label { text: Estado.invernadero === 2 ? "-2 °C" : "12 °C"; font.pixelSize: Style.tamTexto }
                            Label { text: "Humedad aire"; font.pixelSize: Style.tamEtiqueta }
                            Label { text: "68 %"; font.pixelSize: Style.tamTexto }
                            Label { text: "Radiación"; font.pixelSize: Style.tamEtiqueta }
                            Label { text: Estado.invernadero === 2 ? "0 W/m²" : "410 W/m²"; font.pixelSize: Style.tamTexto }
                        }
                    }

                    Tarjeta {
                        Layout.fillWidth: true
                        titulo: "Humedad del suelo"
                        Repeater {
                            model: ListModel {
                                ListElement { sector: "Sector 1"; humedad: "62 %" }
                                ListElement { sector: "Sector 2"; humedad: "58 %" }
                                ListElement { sector: "Sector 3"; humedad: "60 %" }
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: Style.panel ? 44 : Style.altoBoton
                                border.color: Style.borde
                                radius: Style.radio
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Style.separacion
                                    anchors.rightMargin: Style.separacion
                                    Label { text: model.sector; font.pixelSize: Style.tamTexto; Layout.fillWidth: true }
                                    Label { text: model.humedad; font.pixelSize: Style.tamTexto; font.bold: true }
                                    // lo normal va en gris: el color se reserva para lo anormal (ISA-101)
                                    Label { text: "✓ Normal"; color: Style.textoSec; font.pixelSize: Style.tamEtiqueta; Layout.leftMargin: Style.margen }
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
                        font.pixelSize: Style.panel ? 16 : Style.tamEtiqueta
                        color: Style.textoSec
                    }

                    Actuador { nombre: "Bomba"; estado: "Apagada"; fallaPrimera: true }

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
                            Valvula { sector: "S1" }
                            Valvula { sector: "S2" }
                            Valvula { sector: "S3" }
                        }
                    }

                    Actuador { nombre: "Ventanas"; tipo: "porcentaje"; valor: 20 }
                    Actuador { nombre: "Calefacción"; estado: "Apagada" }
                    Actuador { nombre: "Mallas de sombra"; tipo: "porcentaje"; valor: 30 }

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
                            Button { text: "Pasar a manual"; font.pixelSize: Style.tamEtiqueta; Layout.preferredHeight: Style.altoBoton - 8; onClicked: { aviso.visible = false; dialogoModo.open() } }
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
                            else if (modelData !== act.valor) act.enviando = true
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
        texto: "Hay una alarma de helada activa en el invernadero 2 (4,8 °C). Abrir las ventanas al "
               + (actuador ? actuador.valorPendiente : 0) + " % hará bajar más la temperatura."
        textoAceptar: "Abrir igualmente"
        peligro: true
        onAccepted: actuador.enviando = true
    }

    // Cambio de modo con confirmación (RF-05)
    Confirmacion {
        id: dialogoModo
        title: Estado.manual ? "¿Volver a automático?" : "¿Pasar a modo manual?"
        texto: Estado.manual ? "La programación vuelve a aplicarse en el " + Estado.nombres[Estado.invernadero - 1] + "."
                             : "La programación deja de aplicarse en el " + Estado.nombres[Estado.invernadero - 1] + ". Las alarmas siguen activas."
        textoAceptar: Estado.manual ? "Volver a automático" : "Pasar a manual"
        onAccepted: {
            if (Estado.invernadero === 1) Estado.manual1 = !Estado.manual1
            else if (Estado.invernadero === 2) Estado.manual2 = !Estado.manual2
            else Estado.manual3 = !Estado.manual3
            aviso.visible = false
        }
    }
}
