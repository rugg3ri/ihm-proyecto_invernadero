import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Tendencias e históricos · Contenedor E3 «Tendencias» · Solo PC · RF-08, CU3
// Gráfica dibujada a mano con Canvas (borrador: en la versión final irá Qt Graphs).
Rectangle {
    id: root
    property string titulo: "Tendencias"
    property int sector: 1                   // sector de la humedad del suelo
    color: Style.fondo

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.margen

        Label { text: "Tendencias e históricos · " + Estado.nombres[Estado.invernadero - 1]; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto }

        RowLayout {
            Layout.fillWidth: true
            // Rango de tiempo: botones excluyentes (solo uno marcado) · RF-08
            Repeater {
                model: ["24 horas", "7 días", "30 días", "A medida"]
                Button {
                    text: modelData
                    checkable: true
                    autoExclusive: true
                    checked: index === 1
                    font.pixelSize: Style.tamTexto
                    Layout.preferredWidth: 160
                    Layout.preferredHeight: Style.altoBoton
                    // «A medida» pide las fechas en un diálogo
                    onClicked: if (modelData === "A medida") dialogoRango.open()
                }
            }
            Item { Layout.fillWidth: true }
            Switch { text: "Comparar invernaderos"; font.pixelSize: Style.tamEtiqueta }
        }

        RowLayout {
            spacing: Style.separacion
            // Leyenda: cada variable dice en qué eje va (dos ejes con unidades distintas)
            Button { text: "━ Radiación (eje izquierdo, W/m²)"; font.pixelSize: Style.tamEtiqueta; Layout.preferredHeight: Style.altoBoton }
            Button { text: "┅ Humedad del suelo · S" + root.sector + " (eje derecho, %)"; font.pixelSize: Style.tamEtiqueta; Layout.preferredHeight: Style.altoBoton }
            // Selector de sector
            Label { text: "Sector:"; font.pixelSize: Style.tamEtiqueta; Layout.leftMargin: Style.margen }
            Repeater {
                model: [1, 2, 3]
                BotonSeleccion {
                    text: "S" + modelData
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: Style.altoBoton
                    seleccionado: root.sector === modelData
                    onClicked: { root.sector = modelData; grafica.requestPaint() }
                }
            }
            Button { text: "+ Añadir variable (máx. 2)"; flat: true; font.pixelSize: Style.tamEtiqueta; Layout.preferredHeight: Style.altoBoton }
            Item { Layout.fillWidth: true }
            // CU3: después de ver la gráfica, José Luis va a cambiar el riego del sector 1.
            // Se abre Programación con ese riego ya seleccionado (push con propiedades, como en la agenda).
            Button {
                text: "Ir a programación del sector " + root.sector + " ›"
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredHeight: Style.altoBoton
                onClicked: root.StackView.view.push("qrc:/ProgramacionRiego.qml",
                                                    { seleccion: root.sector === 1 ? "Riego · S1 · Lunes · 7:30 · 25 min"
                                                               : root.sector === 2 ? "Riego · S2 · Lunes · 9:30 · 30 min"
                                                               : "Riego · S3 · Lunes · 11:00 · 20 min" })
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Style.blanco
            border.color: Style.borde

            Label { x: 16; y: 12; text: "W/m²"; font.pixelSize: Style.tamEtiqueta }
            Label { x: 16; y: 48; text: "1000"; font.pixelSize: Style.tamEtiqueta }
            Label { x: 16; y: parent.height / 2; text: "500"; font.pixelSize: Style.tamEtiqueta }
            Label { x: 16; y: parent.height - 60; text: "0"; font.pixelSize: Style.tamEtiqueta }
            // Eje derecho: humedad del suelo (%)
            Label { anchors.right: parent.right; anchors.rightMargin: 16; y: 12; text: "% humedad"; font.pixelSize: Style.tamEtiqueta }
            Label { anchors.right: parent.right; anchors.rightMargin: 60; y: 48; text: "100"; font.pixelSize: Style.tamEtiqueta }
            Label { anchors.right: parent.right; anchors.rightMargin: 60; y: parent.height / 2; text: "50"; font.pixelSize: Style.tamEtiqueta }
            Label { anchors.right: parent.right; anchors.rightMargin: 60; y: parent.height - 60; text: "0"; font.pixelSize: Style.tamEtiqueta }

            Canvas {
                id: grafica
                anchors.fill: parent
                anchors.leftMargin: 90
                anchors.rightMargin: 120
                anchors.topMargin: 60
                anchors.bottomMargin: 50
                onPaint: {
                    var ctx = getContext("2d")
                    var w = width, h = height
                    ctx.clearRect(0, 0, w, h)
                    // ejes: izquierdo (radiación), derecho (humedad) y abajo (días)
                    ctx.strokeStyle = Style.textoSec; ctx.lineWidth = 1
                    ctx.beginPath(); ctx.moveTo(0, 0); ctx.lineTo(0, h); ctx.lineTo(w, h); ctx.lineTo(w, 0); ctx.stroke()
                    // radiación: una "campana" por día (7 días)
                    ctx.strokeStyle = Style.azul; ctx.lineWidth = 3
                    ctx.beginPath(); ctx.moveTo(0, h)
                    for (var x = 0; x <= w; x += 4) {
                        var dia = (x / w) * 7
                        var v = Math.max(0, Math.sin((dia % 1) * 2 * Math.PI - Math.PI / 2 + Math.PI / 2))
                        ctx.lineTo(x, h - v * h * 0.85)
                    }
                    ctx.stroke()
                    // humedad del suelo: discontinua, baja el jueves (corte de agua)
                    ctx.strokeStyle = Style.lineaHumedad; ctx.lineWidth = 2; ctx.setLineDash([10, 8])
                    ctx.beginPath()
                    for (x = 0; x <= w; x += 4) {
                        dia = (x / w) * 7
                        var hum = 0.5 + 0.05 * root.sector - (dia > 3 && dia < 4 ? 0.25 * Math.sin((dia - 3) * Math.PI) : 0)
                        if (x === 0) ctx.moveTo(x, h - hum * h); else ctx.lineTo(x, h - hum * h)
                    }
                    ctx.stroke(); ctx.setLineDash([])
                    // marca de alarma (jueves): línea roja
                    ctx.strokeStyle = Style.rojo; ctx.lineWidth = 3
                    ctx.beginPath(); ctx.moveTo(w * 3.5 / 7, 0); ctx.lineTo(w * 3.5 / 7, h); ctx.stroke()
                }
            }

            // Marca de la alarma: al pasar el ratón (o tocarla) enseña su detalle
            Rectangle {
                id: marca
                x: grafica.x + grafica.width * 3.5 / 7 + 8
                y: grafica.y + 8
                width: textoAlarma.implicitWidth + 16
                height: textoAlarma.implicitHeight + 8
                color: Style.rojo
                radius: 4
                Label { id: textoAlarma; anchors.centerIn: parent; color: Style.blanco; font.pixelSize: Style.tamEtiqueta; text: "⚠ Corte de agua · Jue 13:10" }
            }
            MouseArea {
                id: zonaMarca
                x: grafica.x + grafica.width * 3.5 / 7 - 16
                y: grafica.y
                width: marca.width + 32
                height: grafica.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: fichaAlarma.fija = !fichaAlarma.fija
            }

            // Ficha de la alarma
            Rectangle {
                id: fichaAlarma
                property bool fija: false
                visible: zonaMarca.containsMouse || fija
                x: marca.x
                y: marca.y + marca.height + 8
                width: 440
                height: columnaFicha.implicitHeight + 2 * Style.margen
                color: Style.blanco
                border.color: Style.rojo
                border.width: 2
                radius: Style.radio
                ColumnLayout {
                    id: columnaFicha
                    anchors.fill: parent
                    anchors.margins: Style.margen
                    spacing: 6
                    Label { text: "⚠ Alarma: corte de agua · Inv. 1"; font.pixelSize: Style.tamTexto; font.bold: true; color: Style.rojo }
                    Label { text: "Jueves 13:10 · presión de agua 0 bar"; font.pixelSize: Style.tamEtiqueta }
                    Label { text: "Reconocida por Antonio a las 13:12"; font.pixelSize: Style.tamEtiqueta }
                    Label { text: "✓ Resuelta a las 14:02"; font.pixelSize: Style.tamEtiqueta }
                    Button {
                        text: "Ver en el historial ›"
                        font.pixelSize: Style.tamEtiqueta
                        Layout.preferredHeight: Style.altoBoton
                        onClicked: root.StackView.view.push("qrc:/Historial.qml")
                    }
                }
            }

            Row {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                x: 90
                spacing: (grafica.width - 7 * 60) / 6
                Repeater {
                    model: ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb", "Dom"]
                    Label { width: 60; text: modelData; font.pixelSize: Style.tamEtiqueta }
                }
            }
        }
    }

    // Rango a medida (RF-08): desde / hasta
    Confirmacion {
        id: dialogoRango
        width: 480
        title: "Rango a medida"
        textoAceptar: "Aplicar"
        GridLayout {
            columns: 2
            columnSpacing: Style.margen
            rowSpacing: Style.separacion
            Label { text: "Desde"; font.pixelSize: Style.tamEtiqueta }
            ComboBox { model: ["01/12/2026", "05/12/2026", "10/12/2026"]; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: 240 }
            Label { text: "Hasta"; font.pixelSize: Style.tamEtiqueta }
            ComboBox { model: ["18/12/2026", "15/12/2026", "12/12/2026"]; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: 240 }
        }
    }
}
