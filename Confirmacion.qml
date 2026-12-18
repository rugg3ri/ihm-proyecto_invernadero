import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Diálogo de confirmación con los botones en castellano: «acción» y «Cancelar» (como en Windows).
// Uso: Confirmacion { id: c; title: "…"; texto: "…"; textoAceptar: "Guardar"; onAccepted: … }
Dialog {
    id: dialogo
    property string texto: ""
    property string textoAceptar: "Aceptar"
    property bool puedeAceptar: true         // false: el botón de la acción sale desactivado
    property bool peligro: false             // true: la acción va en rojo (p. ej. abrir ventanas con helada)
    default property alias contenido: columna.data

    parent: Overlay.overlay
    anchors.centerIn: parent
    width: Style.panel ? 600 : 640
    modal: true
    focus: true
    padding: Style.margen
    header: Label {
        text: dialogo.title
        padding: Style.margen
        bottomPadding: 0
        font.pixelSize: Style.tamTitulo
        font.bold: true
        color: dialogo.peligro ? Style.rojo : Style.texto
        wrapMode: Text.WordWrap
    }
    font.pixelSize: Style.tamEtiqueta
    background: Rectangle { color: Style.blanco; border.color: dialogo.peligro ? Style.rojo : Style.borde; border.width: dialogo.peligro ? 3 : 1; radius: Style.radio }

    ColumnLayout {
        id: columna
        width: parent.width
        spacing: Style.separacion
        Label {
            visible: dialogo.texto !== ""
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: dialogo.texto
            font.pixelSize: Style.tamTexto
            color: Style.texto
        }
    }

    footer: RowLayout {
        spacing: Style.separacion
        Item { Layout.fillWidth: true }
        Button {
            text: dialogo.textoAceptar
            font.pixelSize: Style.tamTexto
            font.bold: true
            Layout.preferredHeight: Style.altoBoton
            Layout.preferredWidth: Math.max(180, implicitWidth)
            Layout.bottomMargin: Style.margen
            palette.buttonText: dialogo.peligro ? Style.rojo : Style.texto
            enabled: dialogo.puedeAceptar
            opacity: enabled ? 1 : 0.4
            onClicked: dialogo.accept()
        }
        Button {
            text: "Cancelar"
            font.pixelSize: Style.tamTexto
            Layout.preferredHeight: Style.altoBoton
            Layout.preferredWidth: 180
            Layout.rightMargin: Style.margen
            Layout.bottomMargin: Style.margen
            onClicked: dialogo.reject()
        }
    }
}
