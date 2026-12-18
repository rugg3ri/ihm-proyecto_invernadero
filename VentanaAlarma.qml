import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Ventana emergente de alarma crítica (helada, CU2). No se puede cerrar: solo desaparece
// al pulsar «Enterado» (la alarma pasa a reconocida). «Silenciar» solo quita el sonido.
Popup {
    id: ventana
    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Style.panel ? 720 : 820
    modal: true
    closePolicy: Popup.NoAutoClose
    visible: Estado.alarma === 1
    padding: 0
    Overlay.modal: Rectangle { color: Style.sombra }

    background: Rectangle { color: Style.blanco; radius: Style.radio; border.color: Style.rojo; border.width: 4 }

    ColumnLayout {
        width: parent.width
        spacing: 0

        // Franja roja con el tipo de alarma (texto + icono, no solo color)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 72
            color: Style.rojo
            radius: Style.radio
            Label {
                anchors.centerIn: parent
                text: "⚠  ALARMA CRÍTICA · HELADA"
                color: Style.blanco
                font.pixelSize: Style.tamTitulo
                font.bold: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.margins: Style.margen
            spacing: Style.separacion
            Label { text: "Invernadero 2 · Pimiento"; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto }
            Label { text: "Temperatura interior 4,8 °C (umbral 5 °C) · desde las 04:35"; font.pixelSize: Style.tamTexto; color: Style.texto }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 64
                color: Style.rojoClaro
                radius: Style.radio
                Label {
                    anchors.fill: parent
                    anchors.margins: Style.separacion
                    verticalAlignment: Text.AlignVCenter
                    wrapMode: Text.WordWrap
                    text: "Acción recomendada: cierra las ventanas y enciende la calefacción."
                    font.pixelSize: Style.tamTexto
                    font.bold: true
                    color: Style.texto
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Style.separacion
                spacing: Style.margen
                Button {
                    text: Estado.silenciada ? "🔇 Silenciada" : "🔇 Silenciar"
                    enabled: !Estado.silenciada
                    font.pixelSize: Style.tamTexto
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    onClicked: Estado.silenciada = true
                }
                Item { Layout.preferredWidth: Style.margen }   // separa Silenciar de Enterado (HTA 1.2)
                Button {
                    text: "✓ Enterado"
                    font.pixelSize: Style.tamTexto
                    font.bold: true
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    // Sin sesión, pide el usuario antes (RF-09)
                    onClicked: {
                        if (Estado.usuario === "") { ApplicationWindow.window.dialogoUsuario.paraEnterado = true; ApplicationWindow.window.dialogoUsuario.open() }
                        else { Estado.reconocidaPor = Estado.usuario; Estado.alarma = 2 }
                    }
                }
            }
        }
    }
}
