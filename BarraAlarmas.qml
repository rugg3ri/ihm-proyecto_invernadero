import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Zona fija de alarmas: siempre arriba, en todas las pantallas (RF-02).
// Estados (Estado.alarma): 0 sin alarmas · 1 activa · 2 reconocida · 3 resuelta sin reconocer.
// Sin lógica: F3 pasa de un estado al siguiente para enseñarlos todos.
Rectangle {
    id: barra
    readonly property int estado: Estado.alarma
    signal verInvernadero()

    height: Style.altoAlarmas
    color: estado === 1 ? Style.rojo : estado === 0 ? Style.gris : Style.rojoClaro
    border.color: estado === 0 ? Style.borde : Style.rojo
    border.width: estado === 0 ? 1 : 2

    // Sin alarmas
    RowLayout {
        visible: barra.estado === 0
        anchors.fill: parent
        anchors.leftMargin: Style.margen
        anchors.rightMargin: Style.margen
        spacing: Style.separacion

        Label { text: "✓ Sin alarmas activas"; color: Style.texto; font.pixelSize: Style.tamTexto }
        Item { Layout.fillWidth: true }   // empuja lo siguiente a la derecha
        Label { text: "Última: Helada · Inv. 2 · hoy 04:35 · Resuelta"; color: Style.textoSec; font.pixelSize: Style.tamEtiqueta }
    }

    // Con la alarma de helada (CU2) en cualquiera de sus estados
    RowLayout {
        visible: barra.estado !== 0
        anchors.fill: parent
        anchors.leftMargin: Style.margen
        anchors.rightMargin: Style.separacion
        spacing: Style.separacion

        // Contador de alarmas
        Rectangle {
            Layout.preferredWidth: Style.panel ? 48 : 56
            Layout.preferredHeight: Style.panel ? 48 : 56
            radius: width / 2
            color: barra.estado === 1 ? Style.blanco : Style.rojo
            Label {
                anchors.centerIn: parent
                text: "1"
                font.pixelSize: Style.tamTitulo
                font.bold: true
                color: barra.estado === 1 ? Style.rojo : Style.blanco
            }
        }

        Column {
            Layout.fillWidth: true
            Label {
                width: parent.width
                elide: Text.ElideRight
                text: (barra.estado === 1 ? "⚠ ACTIVA" : barra.estado === 2 ? "✓ RECONOCIDA" : "⚠ RESUELTA SIN RECONOCER")
                      + " · HELADA · Inv. 2" + (Style.panel ? "" : " · Pimiento")
                color: barra.estado === 1 ? Style.blanco : Style.rojo
                font.pixelSize: Style.panel ? Style.tamEtiqueta : Style.tamTexto
                font.bold: true
            }
            Label {
                width: parent.width
                elide: Text.ElideRight
                text: barra.estado === 1 ? "04:35 · 4,8 °C (umbral 5 °C)" + (Estado.silenciada ? " · silenciada" : "")
                    : barra.estado === 2 ? "Reconocida por " + Estado.reconocidaPor + " · la helada sigue · 4,8 °C"
                    : "04:35 – 05:10 · nadie la reconoció"
                color: barra.estado === 1 ? Style.blanco : Style.texto
                font.pixelSize: Style.tamEtiqueta
            }
        }

        Button {
            visible: barra.estado === 1
            text: Estado.silenciada ? "🔇 Silenciada" : "🔇 Silenciar"
            enabled: !Estado.silenciada
            focusPolicy: Qt.NoFocus
            font.pixelSize: Style.tamEtiqueta
            Layout.preferredHeight: Style.altoBoton
            Layout.preferredWidth: implicitWidth + 24
            onClicked: Estado.silenciada = true
        }
        Item { visible: barra.estado === 1; Layout.preferredWidth: Style.separacion }   // separa Silenciar de Enterado (HTA 1.2)
        Button {
            visible: barra.estado !== 2
            text: "✓ Enterado"
            focusPolicy: Qt.NoFocus
            font.pixelSize: Style.tamEtiqueta
            font.bold: true
            Layout.preferredHeight: Style.altoBoton
            Layout.preferredWidth: implicitWidth + 24
            // Sin sesión, pide el usuario antes (RF-09)
            onClicked: {
                if (Estado.usuario === "") { ApplicationWindow.window.dialogoUsuario.paraEnterado = true; ApplicationWindow.window.dialogoUsuario.open() }
                else { Estado.reconocidaPor = Estado.usuario; Estado.alarma = barra.estado === 3 ? 0 : 2 }
            }
        }
        Button {
            visible: barra.estado !== 3
            text: "Ver Inv. 2 ›"
            focusPolicy: Qt.NoFocus
            font.pixelSize: Style.tamEtiqueta
            Layout.preferredHeight: Style.altoBoton
            Layout.preferredWidth: implicitWidth + 24
            onClicked: barra.verInvernadero()
        }
    }
}
