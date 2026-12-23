import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Segunda fila: elegir invernadero (1 clic, RF-06) y, al lado, el modo (RF-05).
// En manual sale una franja ámbar «MODO MANUAL» con el tiempo que lleva y, pasadas 2 horas, un aviso.
Rectangle {
    id: fila
    // true en la Vista general: ahí se ven los tres a la vez, así que salen los tres marcados
    property bool todos: false
    height: Style.altoFila
    color: Style.blanco
    border.color: Style.borde

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.margen
        anchors.rightMargin: Style.margen
        spacing: Style.separacion

        Repeater {
            model: Estado.nombres
            BotonSeleccion {
                // marca en el botón lo anormal del invernadero (texto + icono)
                readonly property bool enAlarma: supervisor.avisos[index] !== ""
                readonly property bool enManual: index === 0 ? Estado.manual1 : index === 1 ? Estado.manual2 : Estado.manual3
                text: (enAlarma ? "⚠ " : enManual ? "✋ " : "") + modelData
                font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                Layout.preferredWidth: Style.panel ? 200 : 220
                Layout.preferredHeight: Style.altoBoton
                seleccionado: fila.todos || Estado.invernadero === index + 1
                onClicked: Estado.invernadero = index + 1
            }
        }

        // Automático: indicador pequeño en gris (color + icono + texto, nunca solo color, RNF-03)
        Rectangle {
            visible: !Estado.manual
            Layout.leftMargin: Style.panel ? 0 : Style.margen
            Layout.preferredHeight: 40
            Layout.preferredWidth: textoAuto.implicitWidth + 24
            radius: Style.radio
            color: Style.gris
            border.color: Style.borde
            Label {
                id: textoAuto
                anchors.centerIn: parent
                text: "⟳ Automático"
                color: Style.texto
                font.pixelSize: Style.tamEtiqueta
                font.bold: true
            }
        }
        Item { visible: !Estado.manual; Layout.fillWidth: true }

        // Manual: franja ámbar que ocupa el resto de la fila
        Rectangle {
            visible: Estado.manual
            Layout.fillWidth: true
            Layout.leftMargin: Style.panel ? 0 : Style.margen
            Layout.preferredHeight: Style.altoBoton
            radius: Style.radio
            color: Style.ambar
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.separacion
                anchors.rightMargin: Style.separacion
                spacing: 0
                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: "✋ MODO MANUAL · " + Estado.tiempoManual
                    color: Style.blanco
                    font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                    font.bold: true
                }
                Label {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Estado.masDeDosHoras ? (Style.panel ? "⚠ Más de 2 h: vuelve a automático" : "⚠ Más de 2 h en manual: vuelve a automático cuando puedas")
                                               : "La programación no se aplica"
                    color: Style.blanco
                    font.pixelSize: Style.tamEtiqueta
                    font.bold: Estado.masDeDosHoras
                }
            }
        }
    }
}
