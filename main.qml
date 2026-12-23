import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Esqueleto del prototipo (borrador, sin lógica):
//   fila 1: zona fija de alarmas
//   fila 2: invernadero seleccionado + modo
//   debajo: menú a la izquierda (con el usuario abajo) y StackView con las pantallas
ApplicationWindow {
    id: ventana
    // Tamaño según la plataforma (RNF-01): PC 1920×1080 · panel de la caseta 1024×600
    width: Style.anchoVentana
    height: Style.altoVentana
    visible: true
    // PC: ventana maximizada · panel: ventana de 1024×600 (F2)
    Component.onCompleted: if (!Style.panel) showMaximized()
    title: "Invernaderos · Prototipo"
    color: Style.fondo

    // Diálogos de toda la aplicación (las pantallas los abren con ApplicationWindow.window.<nombre>)
    property alias dialogoUsuario: dialogoUsuario
    DialogoUsuario { id: dialogoUsuario }
    VentanaAlarma { }

    // Ventana para provocar fallos en la demostración: F9 (o Ctrl+Mayús+F) la abre y la cierra
    VentanaFallos { id: ventanaFallos }
    Shortcut {
        sequences: ["F9", "Ctrl+Shift+F"]
        context: Qt.ApplicationShortcut      // funciona desde las dos ventanas
        onActivated: ventanaFallos.visible = !ventanaFallos.visible
    }

    // Atajos de los mismos fallos en el invernadero seleccionado
    // F5 helada · F6 bomba averiada · F7 sensor sin datos · F8 corte de agua (otra vez = se arregla)
    Shortcut { sequence: "F5"; onActivated: Estado.sim.provocarHelada(!Estado.sim.falloHelada) }
    Shortcut { sequence: "F6"; onActivated: Estado.sim.provocarFalloBomba(!Estado.sim.falloBomba) }
    Shortcut { sequence: "F7"; onActivated: Estado.sim.provocarFalloSensor(!Estado.sim.falloSensor) }
    Shortcut { sequence: "F8"; onActivated: Estado.sim.provocarCorteAgua(!Estado.sim.falloAgua) }

    // F4: cambia el modo del invernadero seleccionado sin pedir confirmación (solo para probar)
    Shortcut {
        sequence: "F4"
        onActivated: Estado.sim.ponerManual(!Estado.manual)
    }
    Shortcut {
        sequence: "F2"                       // cambia entre PC y panel de la caseta
        onActivated: {
            Style.panel = !Style.panel
            if (Style.panel) {
                // primero se sale de maximizada y luego se pone el tamaño del panel
                ventana.showNormal()
                ventana.width = Style.anchoVentana
                ventana.height = Style.altoVentana
            }
            else ventana.showMaximized()
            // en el panel no existen Tendencias, Programación ni Consignas: vuelve a la Vista general
            if (Style.panel && ["Tendencias", "Programación del riego", "Consignas de clima"].indexOf(pila.currentItem.titulo) >= 0) {
                pila.clear()
                pila.push("qrc:/VistaGeneral.qml")
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        BarraAlarmas {
            id: alarmas
            Layout.fillWidth: true
            // «Ver Inv. 2»: abre el detalle del invernadero con la alarma
            onVerInvernadero: {
                Estado.invernadero = supervisor.invernadero
                pila.clear()
                pila.push("qrc:/VistaGeneral.qml")
                pila.push("qrc:/DetalleInvernadero.qml")
            }
        }

        FilaInvernaderos {
            Layout.fillWidth: true
            // en la Vista general y en el Historial se ven los tres invernaderos a la vez
            todos: pila.currentItem ? ["Vista general", "Historial de alarmas"].indexOf(pila.currentItem.titulo) >= 0 : false
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            MenuLateral {
                Layout.fillHeight: true
                Layout.preferredWidth: Style.anchoMenu
                // la pantalla de arriba de la pila dice cuál es (property titulo)
                actual: pila.currentItem ? pila.currentItem.titulo : ""
                onElegida: function(archivo) {
                    pila.clear()
                    pila.push("qrc:/" + archivo)
                }
            }

            StackView {
                id: pila
                objectName: "pila"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                initialItem: "qrc:/VistaGeneral.qml"
            }
        }
    }
}
