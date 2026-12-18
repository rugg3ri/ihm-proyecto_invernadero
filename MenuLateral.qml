import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Menú de la izquierda, siempre visible. Avisa con una señal y main.qml cambia la pantalla.
// El usuario va abajo a la izquierda (RF-09: queda registrado quién hace cada acción).
Rectangle {
    id: menu
    property string actual: ""                 // título de la pantalla que se ve
    signal elegida(string archivo)

    width: Style.anchoMenu
    color: Style.blanco
    border.color: Style.borde

    ListModel {
        id: opciones
        // soloPC: en el panel de la caseta no aparecen (diseño conceptual, entrega 3)
        ListElement { texto: "Vista general";          archivo: "VistaGeneral.qml";      soloPC: false }
        ListElement { texto: "Historial de alarmas";   archivo: "Historial.qml";         soloPC: false }
        ListElement { texto: "Tendencias";             archivo: "Tendencias.qml";        soloPC: true }
        ListElement { texto: "Programación del riego"; archivo: "ProgramacionRiego.qml"; soloPC: true }
        ListElement { texto: "Consignas de clima";     archivo: "Consignas.qml";         soloPC: true }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.separacion
        spacing: 8

        Repeater {
            model: opciones
            BotonSeleccion {
                text: model.texto
                visible: !(model.soloPC && Style.panel)
                Layout.fillWidth: true
                Layout.preferredHeight: Style.altoBoton
                seleccionado: menu.actual === model.texto
                onClicked: menu.elegida(model.archivo)
            }
        }

        Item { Layout.fillHeight: true }   // empuja el usuario abajo

        Label { text: Estado.usuario === "" ? "Sin sesión" : Estado.usuario; color: Style.texto; font.pixelSize: Style.tamEtiqueta; font.bold: true }
        Label { visible: Estado.usuario !== ""; text: Estado.perfil; color: Style.textoSec; font.pixelSize: Style.tamEtiqueta }
        Button {
            text: "Cambiar usuario"
            focusPolicy: Qt.NoFocus
            Layout.fillWidth: true
            Layout.preferredHeight: Style.altoBoton
            font.pixelSize: Style.tamEtiqueta
            onClicked: ApplicationWindow.window.dialogoUsuario.open()
        }
    }
}
