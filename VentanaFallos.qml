import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Ventana para la DEMOSTRACIÓN: provoca los fallos del simulador (helada, bomba averiada,
// sensor sin datos y corte de agua) en cada invernadero. No es parte de la interfaz del
// operario: es como el panel de pruebas del instalador. Se abre y se cierra con F9 o Ctrl+Mayús+F.
// CAMBIO SIMULADOR: usa las funciones provocar… de nuestro simulador provisional.
Window {
    id: fallos
    title: "Simulador · provocar fallos (solo demostración)"
    // el tamaño se ajusta a lo que hay dentro
    width: 960
    height: contenido.implicitHeight + 2 * Style.margen
    color: Style.fondo

    // Botón de un fallo: gris si no está, rojo con ⚠ si está provocado (color solo para lo anormal)
    component BotonFallo: Button {
        id: boton
        property string nombre
        property bool activo: false
        Layout.fillWidth: true
        implicitHeight: Style.altoBoton
        focusPolicy: Qt.NoFocus
        font.pixelSize: Style.tamEtiqueta
        font.bold: activo
        text: (activo ? "⚠ " : "") + nombre + (activo ? " · quitar" : "")
        contentItem: Label {
            text: boton.text
            font: boton.font
            color: boton.activo ? Style.blanco : Style.texto
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: Style.radio
            color: boton.activo ? Style.rojo : boton.down ? Style.gris : Style.blanco
            border.color: boton.activo ? Style.rojo : Style.borde
        }
    }

    // al abrirla, que quede delante de la aplicación
    onVisibleChanged: if (visible) raise()

    ColumnLayout {
        id: contenido
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.separacion

        Label { text: "Provocar fallos en el simulador"; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: "Pulsa un fallo para provocarlo y otra vez para quitarlo. La aplicación lo detecta sola. "
                + "La helada tarda algo más de un minuto en bajar del umbral (5 °C de partida)."
            font.pixelSize: Style.tamEtiqueta
            color: Style.textoSec
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Style.separacion

            // Una tarjeta por invernadero
            Repeater {
                model: 3
                Tarjeta {
                    readonly property var sim: Estado.sims[index]
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    titulo: Estado.nombres[index]

                    Label {
                        text: "Interior " + (sim.sensorTempOk ? sim.tempInterior.toLocaleString(Estado.es, 'f', 1) + " °C" : "-- °C")
                            + "\nExterior " + sim.tempExterior.toLocaleString(Estado.es, 'f', 1) + " °C"
                        font.pixelSize: Style.tamEtiqueta
                        color: Style.textoSec
                    }
                    BotonFallo { nombre: "Helada";           activo: sim.falloHelada; onClicked: sim.provocarHelada(!activo) }
                    BotonFallo { nombre: "Bomba averiada";   activo: sim.falloBomba;  onClicked: sim.provocarFalloBomba(!activo) }
                    BotonFallo { nombre: "Sensor sin datos"; activo: sim.falloSensor; onClicked: sim.provocarFalloSensor(!activo) }
                    BotonFallo { nombre: "Corte de agua";    activo: sim.falloAgua;   onClicked: sim.provocarCorteAgua(!activo) }
                }
            }
        }

        Button {
            text: "Cerrar (F9)"
            Layout.alignment: Qt.AlignRight
            Layout.preferredWidth: 180
            Layout.preferredHeight: Style.altoBoton
            font.pixelSize: Style.tamTexto
            onClicked: fallos.close()
        }
    }
}
