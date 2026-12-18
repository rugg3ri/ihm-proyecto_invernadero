import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Historial de alarmas y eventos · Contenedor E3 «Historial» · RF-02, RF-03, RF-09
// Filtrar por fecha, tipo e invernadero (los filtros no filtran: no hay lógica).
// Tocar una fila abre su detalle. Los cambios dicen el valor anterior → nuevo.
Rectangle {
    id: root
    property string titulo: "Historial de alarmas"
    color: Style.fondo

    // estado: Activa · Reconocida · Resuelta · Resuelta sin reconocer · "—" (eventos que no son alarmas)
    ListModel {
        id: eventos
        ListElement { cuando: "Hoy 9:12";   inv: "Inv 2"; tipo: "Cambio de modo"; que: "Automático → Manual";             estado: "—";                      quien: "Antonio";   detalle: "Antonio pasó el invernadero 2 a manual desde el panel de la caseta." }
        ListElement { cuando: "Hoy 9:05";   inv: "Inv 2"; tipo: "Accionamiento";  que: "Calefacción: Apagada → Encendida"; estado: "—";                      quien: "Antonio";   detalle: "Orden enviada a las 9:05:10 y confirmada por el equipo a las 9:05:12." }
        ListElement { cuando: "Hoy 7:40";   inv: "Inv 3"; tipo: "Alarma";         que: "Temperatura alta · 31 °C";         estado: "Resuelta";               quien: "Antonio";   detalle: "Temperatura interior 31 °C (umbral 30 °C) de 7:40 a 8:15. Reconocida por Antonio a las 7:42. Resuelta a las 8:15." }
        ListElement { cuando: "Hoy 5:10";   inv: "Inv 1"; tipo: "Alarma";         que: "Humedad del suelo baja · S2";      estado: "Resuelta sin reconocer"; quien: "—";         detalle: "Humedad del suelo del sector 2 en 28 % (umbral 30 %) de 5:10 a 5:40. Se resolvió sola y nadie la reconoció." }
        ListElement { cuando: "Hoy 4:35";   inv: "Inv 2"; tipo: "Alarma";         que: "Helada · 4,8 °C";                  estado: "Reconocida";             quien: "Antonio";   detalle: "Temperatura interior 4,8 °C (umbral 5 °C). Salta la alarma crítica con ventana emergente; se resuelve al superar 6 °C durante 5 minutos." }
        ListElement { cuando: "Ayer 13:10"; inv: "Inv 1"; tipo: "Alarma";         que: "Corte de agua";                    estado: "Resuelta";               quien: "Antonio";   detalle: "Presión de agua 0 bar de 13:10 a 14:02. Reconocida por Antonio a las 13:12. Resuelta a las 14:02." }
        ListElement { cuando: "Ayer 8:00";  inv: "Inv 3"; tipo: "Programación";   que: "Riego sector 1: 20 → 25 min";      estado: "—";                      quien: "José Luis"; detalle: "José Luis cambió la duración del riego del sector 1 (lunes 7:30) de 20 a 25 minutos." }
        ListElement { cuando: "02/12 10:20"; inv: "Inv 2"; tipo: "Consigna";      que: "Umbral de helada: 3 → 5 °C";       estado: "—";                      quien: "José Luis"; detalle: "José Luis cambió el umbral de la alarma de helada de 3 °C a 5 °C." }
    }

    // Anchos de columna en proporción al ancho de la pantalla (sirve en PC y en panel),
    // compartidos por la cabecera y las filas (continuidad)
    // En el panel no cabe la columna «Tipo»: las alarmas llevan ⚠ delante de «Qué pasó»
    readonly property var pesos: Style.panel ? [0.12, 0.07, 0, 0.32, 0.35, 0.14] : [0.13, 0.07, 0.16, 0.30, 0.20, 0.14]
    readonly property real anchoUtil: root.width - 4 * Style.margen

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.margen

        Label { text: "Historial de alarmas y eventos"; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto }

        // Filtros
        RowLayout {
            spacing: Style.margen * 2
            ColumnLayout {
                Label { text: "Fecha"; font.pixelSize: Style.tamEtiqueta }
                ComboBox { model: ["Últimos 7 días", "Hoy", "Últimos 30 días"]; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: Style.panel ? 220 : 260; Layout.preferredHeight: Style.altoBoton }
            }
            ColumnLayout {
                Label { text: "Tipo"; font.pixelSize: Style.tamEtiqueta }
                ComboBox { model: ["Todos", "Alarma", "Cambio de modo", "Accionamiento", "Programación", "Consigna"]; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: Style.panel ? 220 : 260; Layout.preferredHeight: Style.altoBoton }
            }
            ColumnLayout {
                Label { text: "Invernadero"; font.pixelSize: Style.tamEtiqueta }
                ComboBox { model: ["Todos", "Inv. 1", "Inv. 2", "Inv. 3"]; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: Style.panel ? 220 : 260; Layout.preferredHeight: Style.altoBoton }
            }
        }

        // Tabla: cabecera + ListView
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Style.blanco
            border.color: Style.borde

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    color: Style.gris
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        x: Style.margen
                        Repeater {
                            model: ["Cuándo", "Inv.", "Tipo", "Qué pasó", "Estado", "Quién"]
                            Label { visible: width > 0; width: root.anchoUtil * root.pesos[index]; elide: Text.ElideRight; text: modelData; font.pixelSize: Style.tamEtiqueta; font.bold: true }
                        }
                    }
                }

                ListView {
                    id: lista
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: eventos
                    ScrollBar.vertical: ScrollBar { width: 16 }
                    delegate: Rectangle {
                        // las alarmas sin reconocer van marcadas (texto + icono + color)
                        // la helada de hoy sigue a la barra de alarmas (Estado.alarma)
                        readonly property bool esHelada: model.que.indexOf("Helada") === 0
                        readonly property string estadoReal: !esHelada ? model.estado
                            : Estado.alarma === 1 ? "Activa" : Estado.alarma === 2 ? "Reconocida"
                            : Estado.alarma === 3 ? "Resuelta sin reconocer" : "Resuelta"
                        readonly property string quienReal: !esHelada ? model.quien : Estado.alarma === 1 || Estado.alarma === 3 ? "—" : Estado.reconocidaPor
                        readonly property bool pendiente: estadoReal === "Activa" || estadoReal === "Resuelta sin reconocer"
                        width: ListView.view.width
                        height: 64
                        color: zona.pressed ? Style.gris : index % 2 === 0 ? Style.blanco : Style.fondo
                        // Toda la fila se puede tocar: abre el detalle
                        MouseArea {
                            id: zona
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { ventanaDetalle.fila = model; ventanaDetalle.estado = estadoReal; ventanaDetalle.quien = quienReal; ventanaDetalle.open() }
                        }
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: Style.margen
                            Label { width: root.anchoUtil * root.pesos[0]; elide: Text.ElideRight; text: model.cuando; font.pixelSize: Style.tamEtiqueta }
                            Label { width: root.anchoUtil * root.pesos[1]; elide: Text.ElideRight; text: model.inv;    font.pixelSize: Style.tamEtiqueta }
                            Label { visible: width > 0; width: root.anchoUtil * root.pesos[2]; elide: Text.ElideRight; text: (model.tipo === "Alarma" ? "⚠ " : "") + model.tipo; font.pixelSize: Style.tamEtiqueta; font.bold: model.tipo === "Alarma"; color: Style.texto }
                            Label { width: root.anchoUtil * root.pesos[3]; elide: Text.ElideRight; text: (Style.panel && model.tipo === "Alarma" ? "⚠ " : "") + model.que; font.pixelSize: Style.tamEtiqueta }
                            Label {
                                width: root.anchoUtil * root.pesos[4]
                                elide: Text.ElideRight
                                text: (pendiente ? "⚠ " : estadoReal === "—" ? "" : "✓ ") + estadoReal
                                font.pixelSize: Style.tamEtiqueta
                                font.bold: pendiente
                                color: pendiente ? Style.rojo : Style.texto
                            }
                            Label { width: root.anchoUtil * root.pesos[5]; elide: Text.ElideRight; text: quienReal + "  ›"; font.pixelSize: Style.tamEtiqueta }
                        }
                    }
                }
            }
        }
    }

    // Detalle de una fila
    Popup {
        id: ventanaDetalle
        property var fila: null
        property string estado: ""
        property string quien: ""
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Style.panel ? 640 : 720
        modal: true
        padding: Style.margen
        background: Rectangle { color: Style.blanco; border.color: Style.borde; radius: Style.radio }
        ColumnLayout {
            width: parent.width
            spacing: Style.separacion
            Label { text: ventanaDetalle.fila ? (ventanaDetalle.fila.tipo === "Alarma" ? "⚠ " : "") + ventanaDetalle.fila.tipo + " · " + ventanaDetalle.fila.inv : ""; font.pixelSize: Style.tamTitulo; font.bold: true }
            Label { text: ventanaDetalle.fila ? ventanaDetalle.fila.que : ""; font.pixelSize: Style.tamTexto; font.bold: true }
            Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: ventanaDetalle.fila ? ventanaDetalle.fila.detalle : ""; font.pixelSize: Style.tamTexto }
            Label { text: ventanaDetalle.fila ? "Cuándo: " + ventanaDetalle.fila.cuando + " · Estado: " + ventanaDetalle.estado + " · Quién: " + ventanaDetalle.quien : ""; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec }
            Button { text: "Cerrar"; Layout.alignment: Qt.AlignRight; Layout.preferredWidth: 180; Layout.preferredHeight: Style.altoBoton; font.pixelSize: Style.tamTexto; onClicked: ventanaDetalle.close() }
        }
    }
}
