import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Cambiar usuario (RF-09): lista de usuarios; PIN de 4 cifras solo para el ingeniero.
// También lo abre «Enterado» cuando no hay sesión (paraEnterado: true).
// PIN de ejemplo del ingeniero: 1234 (no hay lógica real).
Confirmacion {
    id: dialogo
    property bool paraEnterado: false
    property string elegido: ""

    title: paraEnterado ? "¿Quién se da por enterado?" : "Cambiar usuario"
    texto: paraEnterado ? "Para registrar quién atiende la alarma, elige tu usuario." : ""
    textoAceptar: paraEnterado ? "Enterado" : "Entrar"
    z: 10

    onAboutToShow: { elegido = ""; pin.text = "" }
    onAccepted: {
        Estado.usuario = elegido
        if (paraEnterado) { Estado.reconocidaPor = elegido; Estado.alarma = Estado.alarma === 3 ? 0 : 2 }
        paraEnterado = false
    }
    onRejected: paraEnterado = false

    // Botón «Entrar» solo activo con un usuario elegido y, si es el ingeniero, el PIN bien puesto
    puedeAceptar: elegido === "Antonio" || (elegido === "José Luis" && pin.text === "1234")

    Repeater {
        model: [ { nombre: "Antonio",   perfil: "Operario" },
                 { nombre: "José Luis", perfil: "Ingeniero · pide PIN" } ]
        BotonSeleccion {
            Layout.fillWidth: true
            text: modelData.nombre + "  ·  " + modelData.perfil
            font.pixelSize: Style.tamTexto
            seleccionado: dialogo.elegido === modelData.nombre
            onClicked: dialogo.elegido = modelData.nombre
        }
    }

    // PIN (solo para el ingeniero)
    RowLayout {
        visible: dialogo.elegido === "José Luis"
        spacing: Style.separacion
        Label { text: "PIN (4 cifras)"; font.pixelSize: Style.tamTexto }
        TextField {
            id: pin
            echoMode: TextInput.Password
            maximumLength: 4
            inputMethodHints: Qt.ImhDigitsOnly
            validator: IntValidator { bottom: 0; top: 9999 }
            font.pixelSize: Style.tamValor
            Layout.preferredWidth: 160
            Layout.preferredHeight: Style.altoBoton
        }
        Label {
            visible: pin.text.length === 4 && pin.text !== "1234"
            text: "⚠ PIN incorrecto"
            color: Style.rojo
            font.pixelSize: Style.tamEtiqueta
            font.bold: true
        }
    }

    Button {
        visible: !dialogo.paraEnterado && Estado.usuario !== ""
        text: "Cerrar sesión de " + Estado.usuario
        flat: true
        font.pixelSize: Style.tamEtiqueta
        Layout.preferredHeight: Style.altoBoton
        onClicked: { Estado.usuario = ""; dialogo.close() }
    }
}
