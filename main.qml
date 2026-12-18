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
    title: "Invernaderos · Prototipo"
    color: Style.fondo

    // Diálogos de toda la aplicación (las pantallas los abren con ApplicationWindow.window.<nombre>)
    property alias dialogoUsuario: dialogoUsuario
    DialogoUsuario { id: dialogoUsuario }
    VentanaAlarma { }

    // Teclas para probar (no hay lógica real)
    // F3: estado de la alarma de helada: activa → reconocida → resuelta sin reconocer → sin alarmas → activa
    Shortcut { sequence: "F3"; onActivated: { Estado.alarma = (Estado.alarma + 1) % 4; Estado.silenciada = false; Estado.reconocidaPor = Estado.usuario === "" ? "Antonio" : Estado.usuario } }
    // F4: cambia el modo del invernadero seleccionado sin pedir confirmación (solo para probar)
    Shortcut {
        sequence: "F4"
        onActivated: {
            if (Estado.invernadero === 1) Estado.manual1 = !Estado.manual1
            else if (Estado.invernadero === 2) Estado.manual2 = !Estado.manual2
            else Estado.manual3 = !Estado.manual3
        }
    }
    Shortcut {
        sequence: "F2"                       // cambia entre PC y panel de la caseta
        onActivated: {
            Style.panel = !Style.panel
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
                Estado.invernadero = 2
                pila.clear()
                pila.push("qrc:/VistaGeneral.qml")
                pila.push("qrc:/DetalleInvernadero.qml")
            }
        }

        FilaInvernaderos {
            Layout.fillWidth: true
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
