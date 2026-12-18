import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Recuadro blanco con título. Lo que se pone dentro va en una columna (como en las prácticas,
// "default property" deja meter hijos directamente: Tarjeta { titulo: "…"; Label {…} }).
Rectangle {
    id: tarjeta
    property string titulo: ""
    property bool pulsable: false            // true: toda la tarjeta se puede pulsar
    signal pulsada()
    default property alias contenido: columna.data

    color: Style.blanco
    border.color: Style.borde
    radius: Style.radio
    implicitWidth: columna.implicitWidth + 2 * Style.margen
    implicitHeight: columna.implicitHeight + 2 * Style.margen

    // Va debajo del contenido: los botones de dentro siguen funcionando
    MouseArea {
        anchors.fill: parent
        enabled: tarjeta.pulsable
        cursorShape: tarjeta.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: tarjeta.pulsada()
    }

    ColumnLayout {
        id: columna
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.separacion

        Label {
            visible: tarjeta.titulo !== ""
            text: tarjeta.titulo
            font.pixelSize: Style.tamTitulo
            font.bold: true
            color: Style.texto
        }
    }
}
