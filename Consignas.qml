import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Consignas de clima y alarmas · Contenedor E3 «Consignas» · Solo PC · RF-07, RF-09, CU4
// Cada valor con − / + (SpinBox, como la edad en la agenda) y su rango permitido.
// Solo el ingeniero (con PIN) puede cambiarlas; al guardar se confirma con valor anterior → nuevo.
// Los valores salen de C++ (consignas, guardado en consignas.csv) y se aplican al invernadero elegido.
Rectangle {
    id: root
    property string titulo: "Consignas de clima"
    color: Style.fondo

    // Lo guardado del invernadero elegido: { tMin, tMax, humedad, mallas, helada, ultimaFecha, ultimoCambio }
    readonly property var actual: consignas.valores[Estado.invernadero - 1]

    // Vuelve a poner en los campos lo guardado (al entrar, al cambiar de invernadero y al guardar)
    signal restaurar()
    onRestaurar: {
        tMin.valor = actual.tMin; tMax.valor = actual.tMax; humedad.valor = actual.humedad
        mallas.valor = actual.mallas; helada.valor = actual.helada
    }
    Component.onCompleted: restaurar()
    Connections {
        target: Estado
        function onInvernaderoChanged() { root.restaurar() }
    }
    Connections {
        target: consignas
        function onCambiado() { root.restaurar() }
    }

    // Una fila de consigna: etiqueta + rango permitido + SpinBox con unidad
    component Fila: RowLayout {
        property string etiqueta
        property string unidad
        property alias valor: caja.value
        property int inicial: 0              // valor guardado (para «anterior → nuevo»)
        property int minimo: 0
        property int maximo: 100
        property int paso: 1
        readonly property bool cambiada: valor !== inicial
        Layout.fillWidth: true
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 340
            spacing: 0
            Label { text: etiqueta + (cambiada ? "  ✎" : ""); font.pixelSize: Style.tamTexto; font.bold: cambiada }
            Label { text: "Permitido: de " + minimo + " a " + maximo + " " + unidad; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec }
        }
        SpinBox {
            id: caja
            from: minimo; to: maximo; stepSize: paso
            editable: true
            font.pixelSize: Style.tamValor
            Layout.preferredWidth: 280
            Layout.preferredHeight: 64
            textFromValue: function(v) { return v + " " + unidad }
            valueFromText: function(t) { return parseInt(t) }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.margen

        Label { text: "Consignas de clima y alarmas · " + Estado.nombres[Estado.invernadero - 1]; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto }

        // Sin sesión de ingeniero: bloqueadas (RF-09)
        Rectangle {
            visible: !Estado.ingeniero
            Layout.fillWidth: true
            Layout.preferredHeight: Style.altoBoton + 16
            color: Style.ambarClaro
            border.color: Style.ambar
            radius: Style.radio
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Style.margen
                anchors.rightMargin: Style.separacion
                Label {
                    Layout.fillWidth: true
                    text: "🔒 Solo el ingeniero puede cambiar las consignas. Ahora: " + (Estado.usuario === "" ? "sin sesión" : Estado.usuario + " (" + Estado.perfil + ")") + "."
                    font.pixelSize: Style.tamTexto
                    color: Style.texto
                }
                Button {
                    text: "Entrar como ingeniero"
                    font.pixelSize: Style.tamEtiqueta
                    Layout.preferredHeight: Style.altoBoton
                    onClicked: ApplicationWindow.window.dialogoUsuario.open()
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Style.margen

            // Izquierda: Clima y Mallas
            ColumnLayout {
                enabled: Estado.ingeniero        // bloqueadas sin sesión de ingeniero
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: Style.margen

                Tarjeta {
                    Layout.fillWidth: true
                    titulo: "Clima"
                    Fila { id: tMin; etiqueta: "Temperatura mínima"; unidad: "°C"; inicial: root.actual.tMin; maximo: 40 }
                    Fila { id: tMax; etiqueta: "Temperatura máxima"; unidad: "°C"; inicial: root.actual.tMax; maximo: 45 }
                    Fila { id: humedad; etiqueta: "Humedad relativa objetivo"; unidad: "%"; inicial: root.actual.humedad }
                    // Valores incoherentes: aviso junto a los campos (RF-07) y «Guardar» desactivado
                    Label {
                        visible: tMin.valor >= tMax.valor
                        text: "⚠ La máxima tiene que ser mayor que la mínima. No se puede guardar."
                        color: Style.rojo; font.pixelSize: Style.tamEtiqueta; font.bold: true
                    }
                }

                Tarjeta {
                    Layout.fillWidth: true
                    titulo: "Mallas de sombreo"
                    Fila { id: mallas; etiqueta: "Desplegar mallas a partir de"; unidad: "W/m²"; inicial: root.actual.mallas; minimo: 200; maximo: 1200; paso: 50 }
                }
            }

            // Derecha: Umbral de helada y Último cambio
            ColumnLayout {
                Layout.preferredWidth: 620
                Layout.alignment: Qt.AlignTop
                spacing: Style.margen

                Tarjeta {
                    enabled: Estado.ingeniero
                    Layout.fillWidth: true
                    titulo: "Umbral alarma helada"
                    Fila { id: helada; etiqueta: "Umbral"; unidad: "°C"; inicial: root.actual.helada; minimo: -5; maximo: 10 }
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        font.pixelSize: Style.tamEtiqueta
                        color: Style.textoSec
                        text: "Si la temperatura interior baja de " + helada.valor + " °C salta la alarma crítica «Helada». "
                            + "Se da por resuelta al superar " + (helada.valor + 1) + " °C."
                    }
                    Label {
                        visible: helada.valor >= tMin.valor
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: "⚠ El umbral de helada tiene que ser menor que la temperatura mínima. No se puede guardar."
                        color: Style.rojo; font.pixelSize: Style.tamEtiqueta; font.bold: true
                    }
                }

                Tarjeta {
                    Layout.fillWidth: true
                    titulo: "Último cambio"
                    Label { text: root.actual.ultimaFecha; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec }
                    Label { Layout.fillWidth: true; wrapMode: Text.WordWrap; text: root.actual.ultimoCambio; font.pixelSize: Style.tamTexto }
                }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            readonly property bool hayCambios: tMin.cambiada || tMax.cambiada || humedad.cambiada || mallas.cambiada || helada.cambiada
            Button {
                text: "Descartar cambios"
                enabled: parent.hayCambios
                font.pixelSize: Style.tamTexto
                Layout.preferredWidth: 240
                Layout.preferredHeight: Style.altoBoton
                onClicked: root.restaurar()
            }
            Button {
                text: "Guardar"
                highlighted: true
                enabled: Estado.ingeniero && parent.hayCambios && tMin.valor < tMax.valor && helada.valor < tMin.valor
                font.pixelSize: Style.tamTexto
                Layout.preferredWidth: 200
                Layout.preferredHeight: Style.altoBoton
                onClicked: confirmar.open()
            }
        }
    }

    // Confirmación con valor anterior → nuevo de lo que cambia
    Confirmacion {
        id: confirmar
        title: "¿Guardar las consignas?"
        texto: (tMin.cambiada ? "Temperatura mínima: " + tMin.inicial + " → " + tMin.valor + " °C\n" : "")
             + (tMax.cambiada ? "Temperatura máxima: " + tMax.inicial + " → " + tMax.valor + " °C\n" : "")
             + (humedad.cambiada ? "Humedad objetivo: " + humedad.inicial + " → " + humedad.valor + " %\n" : "")
             + (mallas.cambiada ? "Mallas: " + mallas.inicial + " → " + mallas.valor + " W/m²\n" : "")
             + (helada.cambiada ? "Umbral de helada: " + helada.inicial + " → " + helada.valor + " °C\n" : "")
             + "Se aplicará en el " + Estado.nombres[Estado.invernadero - 1] + "."
        textoAceptar: "Guardar"
        // C++ guarda, lo aplica al invernadero y lo apunta en el historial;
        // después avisa (cambiado) y los campos se ponen con lo guardado
        onAccepted: consignas.guardar(Estado.invernadero, tMin.valor, tMax.valor, humedad.valor, mallas.valor, helada.valor)
    }
}
