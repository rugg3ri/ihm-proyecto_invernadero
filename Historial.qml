import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Historial de alarmas y eventos · Contenedor E3 «Historial» · RF-02, RF-03, RF-09
// Filtrar por fecha, tipo e invernadero (el filtro lo hace FiltroHistorial en C++).
// Tocar una fila abre su detalle. Los cambios dicen el valor anterior → nuevo.
Rectangle {
    id: root
    property string titulo: "Historial de alarmas"
    color: Style.fondo

    // Las filas salen del historial en C++ (historial.csv), ya filtradas (historialFiltrado).
    // estado: Activa · Reconocida · Resuelta · Resuelta sin reconocer · Sin cerrar · "—" (eventos que no son alarmas)

    // Anchos de columna en proporción al ancho de la pantalla (sirve en PC y en panel),
    // compartidos por la cabecera y las filas (continuidad)
    // En el panel no cabe la columna «Tipo»: las alarmas llevan ⚠ delante de «Qué pasó»
    readonly property var pesos: Style.panel ? [0.16, 0.08, 0, 0.32, 0.30, 0.14] : [0.13, 0.07, 0.16, 0.30, 0.20, 0.14]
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
                ComboBox { model: ["Últimos 7 días", "Hoy", "Últimos 30 días"]; onActivated: historialFiltrado.dias = [7, 1, 30][currentIndex]; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: Style.panel ? 220 : 260; Layout.preferredHeight: Style.altoBoton }
            }
            ColumnLayout {
                Label { text: "Tipo"; font.pixelSize: Style.tamEtiqueta }
                ComboBox { model: ["Todos", "Alarma", "Cambio de modo", "Accionamiento", "Programación", "Consigna"]; onActivated: historialFiltrado.tipo = currentText; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: Style.panel ? 220 : 260; Layout.preferredHeight: Style.altoBoton }
            }
            ColumnLayout {
                Label { text: "Invernadero"; font.pixelSize: Style.tamEtiqueta }
                ComboBox { model: ["Todos", "Inv. 1", "Inv. 2", "Inv. 3"]; onActivated: historialFiltrado.inv = currentIndex; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: Style.panel ? 220 : 260; Layout.preferredHeight: Style.altoBoton }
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
                    model: historialFiltrado
                    ScrollBar.vertical: ScrollBar { width: 16 }
                    delegate: Rectangle {
                        // las alarmas sin reconocer van marcadas (texto + icono + color)
                        readonly property bool pendiente: model.estado === "Activa" || model.estado === "Resuelta sin reconocer"
                        width: ListView.view.width
                        height: 64
                        color: zona.pressed ? Style.gris : index % 2 === 0 ? Style.blanco : Style.fondo
                        // Toda la fila se puede tocar: abre el detalle
                        MouseArea {
                            id: zona
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { ventanaDetalle.fila = model; ventanaDetalle.estado = model.estado; ventanaDetalle.quien = model.quien; ventanaDetalle.open() }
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
                                text: (pendiente ? "⚠ " : model.estado === "—" ? "" : "✓ ") + model.estado
                                font.pixelSize: Style.tamEtiqueta
                                font.bold: pendiente
                                color: pendiente ? Style.rojo : Style.texto
                            }
                            Label { width: root.anchoUtil * root.pesos[5]; elide: Text.ElideRight; text: model.quien + "  ›"; font.pixelSize: Style.tamEtiqueta }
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
