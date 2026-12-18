import QtQuick
import QtQuick.Controls
import "estilo"

// Botón para elegir una opción (menú e invernaderos).
// Dibujamos nosotros el fondo: así solo se ve marcado el que tiene "seleccionado: true"
// y no se queda pintado el último que se pulsó (foco / ratón del estilo de Windows).
Button {
    id: boton
    property bool seleccionado: false

    focusPolicy: Qt.NoFocus          // al pulsar no se queda con el foco
    font.pixelSize: Style.tamEtiqueta
    implicitHeight: Style.altoBoton

    contentItem: Label {
        text: boton.text
        font: boton.font
        color: boton.seleccionado ? Style.blanco : Style.texto
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        wrapMode: Text.WordWrap      // si no cabe (panel), pasa a dos líneas en vez de cortarse
        maximumLineCount: 2
    }

    background: Rectangle {
        radius: Style.radio
        color: boton.seleccionado ? Style.azul
             : boton.down ? Style.gris : Style.blanco
        border.color: boton.seleccionado ? Style.azul : Style.borde
    }
}
