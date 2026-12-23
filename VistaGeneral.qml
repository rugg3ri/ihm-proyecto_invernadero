import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Vista general · Contenedor E3 «Vista general» · RF-06, RF-01, CU1
// Los 3 invernaderos de un vistazo: estado, modo, avisos y valores clave, y entrar en uno.
Rectangle {
    id: root
    property string titulo: "Vista general"
    color: Style.fondo

    // Datos fijos de ejemplo: el 1 normal, el 2 con la helada (CU2) y el 3 en manual.
    // Lo que cambia (alarma y modo) sale de Estado, para que todas las pantallas digan lo mismo.
    ListModel {
        id: invernaderos
        ListElement { numero: 1; cultivo: "Tomate";   aviso: "Sin avisos" }
        ListElement { numero: 2; cultivo: "Pimiento"; aviso: "Sin avisos" }
        ListElement { numero: 3; cultivo: "Tomate";   aviso: "Sin avisos" }
    }

    // Recuadro de un valor: nombre a la izquierda, valor grande y unidad a la derecha (RNF-03: 32 px)
    component Valor: Rectangle {
        property string nombre
        property string valor
        property string unidad
        Layout.fillWidth: true
        Layout.preferredHeight: Style.panel ? 44 : 64
        radius: Style.radio
        color: Style.blanco
        border.color: Style.borde
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.separacion
            anchors.rightMargin: Style.separacion
            Label { text: nombre; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec; Layout.fillWidth: true }
            Label { text: valor; font.pixelSize: Style.tamValor; font.bold: true; color: Style.texto }
            Label { text: unidad; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.margen

        // Título y acceso al historial
        RowLayout {
            Layout.fillWidth: true
            Label { text: "Vista general"; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto; Layout.fillWidth: true }
            Button {
                id: botonHistorial
                text: "Historial"
                focusPolicy: Qt.NoFocus
                font.pixelSize: Style.tamTexto
                font.bold: true
                Layout.preferredWidth: Style.panel ? 150 : 180
                Layout.preferredHeight: Style.panel ? 44 : Style.altoBoton
                onClicked: root.StackView.view.push("qrc:/Historial.qml")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumHeight: 440        // en el PC no crecen más; en el panel se encogen
            spacing: Style.margen

            Repeater {
                model: invernaderos
                Tarjeta {
                    id: tarjeta
                    readonly property var sim: Estado.sims[model.numero - 1]     // simulador de este invernadero
                    readonly property bool enAlarma: supervisor.avisos[model.numero - 1] !== ""
                    readonly property bool enManual: model.numero === 1 ? Estado.manual1 : model.numero === 2 ? Estado.manual2 : Estado.manual3
                    readonly property bool hayAviso: enAlarma || enManual
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1     // las 3 tarjetas igual de anchas
                    Layout.fillHeight: true
                    titulo: "Invernadero " + model.numero
                    // toda la tarjeta se puede pulsar (además del botón de abajo)
                    pulsable: true
                    onPulsada: {
                        Estado.invernadero = model.numero
                        root.StackView.view.push("qrc:/DetalleInvernadero.qml")
                    }
                    border.color: enAlarma ? Style.rojo : enManual ? Style.ambar : Style.borde
                    border.width: hayAviso ? 3 : 1

                    Label { text: model.cultivo; font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto; color: Style.textoSec }

                    // Estado y modo, uno al lado del otro
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Style.panel ? 6 : Style.separacion
                        Rectangle {
                            Layout.preferredWidth: textoEstado.implicitWidth + (Style.panel ? 14 : 32)
                            Layout.preferredHeight: Style.panel ? 36 : 44
                            radius: Style.radio
                            color: tarjeta.enAlarma ? Style.rojo : Style.gris
                            border.color: tarjeta.enAlarma ? Style.rojo : Style.borde
                            Label {
                                id: textoEstado
                                anchors.centerIn: parent
                                text: tarjeta.enAlarma ? "⚠ Alarma" : "✓ Normal"
                                color: tarjeta.enAlarma ? Style.blanco : Style.texto
                                font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                                font.bold: tarjeta.enAlarma
                            }
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Style.panel ? 36 : 44
                            radius: Style.radio
                            color: tarjeta.enManual ? Style.ambar : Style.blanco
                            border.color: tarjeta.enManual ? Style.ambar : Style.borde
                            Label {
                                anchors.centerIn: parent
                                text: tarjeta.enManual ? "✋ Manual" : "⟳ Automático"
                                font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                                font.bold: tarjeta.enManual
                                color: tarjeta.enManual ? Style.blanco : Style.texto
                            }
                        }
                    }

                    // Qué pasa (si hay aviso, en negrita)
                    Label {
                        Layout.fillWidth: true
                        text: tarjeta.enAlarma ? "⚠ " + supervisor.avisos[model.numero - 1]
                            : tarjeta.enManual ? "✋ En manual desde hace " + supervisor.tiemposManual[model.numero - 1]
                            : model.aviso
                        wrapMode: Text.WordWrap
                        font.pixelSize: Style.tamEtiqueta
                        font.bold: tarjeta.hayAviso
                        color: tarjeta.enAlarma ? Style.rojo : tarjeta.hayAviso ? Style.texto : Style.textoSec
                    }

                    Valor {
                        nombre: Style.panel ? "Temp." : "Temperatura"
                        valor: tarjeta.sim.sensorTempOk ? tarjeta.sim.tempInterior.toLocaleString(Estado.es, 'f', 1) : "--"
                        unidad: "°C"
                        // en rojo solo si el problema es la temperatura (helada o sensor sin datos)
                        readonly property bool temperaturaMal: supervisor.heladas[model.numero - 1] || !tarjeta.sim.sensorTempOk
                        border.color: temperaturaMal ? Style.rojo : Style.borde
                        color: temperaturaMal ? Style.rojoClaro : Style.blanco
                    }
                    Valor { nombre: "Humedad"; valor: Math.round(tarjeta.sim.humedadInterior); unidad: "%" }

                    Item { Layout.fillHeight: true }

                    Button {
                        id: botonVer
                        text: (Style.panel ? "›  Detalles inv. " : "›  Detalles del invernadero ") + model.numero
                        focusPolicy: Qt.NoFocus
                        Layout.fillWidth: true
                        Layout.preferredHeight: Style.panel ? 44 : Style.altoBoton
                        font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                        font.bold: true
                        onClicked: {
                            Estado.invernadero = model.numero
                            root.StackView.view.push("qrc:/DetalleInvernadero.qml")
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
