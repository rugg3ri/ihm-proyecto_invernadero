import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtGraphs
import "estilo"

// Tendencias e históricos · Contenedor E3 «Tendencias» · Solo PC · RF-08, CU3
// Gráfica con Qt Graphs. Los datos salen de «medidas» (C++, medidas.cpp):
// una medida cada 10 s de cada invernadero, guardada 7 días en medidas.csv.
// Las marcas rojas son las alarmas del historial dentro del rango.
Rectangle {
    id: root
    property string titulo: "Tendencias"
    property int sector: 1                   // sector de la humedad del suelo
    property var listaAlarmas: []            // alarmas del rango (de medidas.alarmas)
    property var listaHuecos: []             // tramos sin datos (de medidas.huecos)
    color: Style.fondo

    // Al comparar, cada invernadero con su color y su trazo (0 continuo, 1 discontinuo, 2 puntos).
    // Sin rojo, ámbar ni verde: en la aplicación ya significan alarma, manual y «sin alarmas».
    readonly property var colores: [Style.azul, Style.morado, Style.texto]

    // Muestra de un trazo para la leyenda (igual que la línea de la gráfica)
    component Trazo: Row {
        property color color
        property int tipo: 0
        spacing: tipo === 2 ? 3 : 4
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Repeater {
            model: tipo === 0 ? 1 : tipo === 1 ? 3 : 6
            Rectangle { width: tipo === 0 ? 36 : tipo === 1 ? 8 : 3; height: 3; color: parent.color }
        }
    }

    // Escala de cada variable (mismo orden que medidas.variables):
    // T. interior, T. exterior, humedad del aire, radiación, humedad del suelo
    readonly property var minimos:    [-10, -10,   0,    0,   0]
    readonly property var maximos:    [ 40,  40, 100, 1000, 100]
    readonly property var divisiones: [ 10,  10,  20,  200,  20]

    // Vuelve a pedir los datos a C++ (al entrar, con cada medida nueva y al cambiar algo)
    signal repintar()
    onRepintar: {
        medidas.rellenar(serie1, Estado.invernadero, variable1.currentIndex, root.sector)
        medidas.rellenar(serie2, Estado.invernadero, variable2.currentIndex, root.sector)
        medidas.rellenar(comparar1, 1, variable1.currentIndex, root.sector)
        medidas.rellenar(comparar2, 2, variable1.currentIndex, root.sector)
        medidas.rellenar(comparar3, 3, variable1.currentIndex, root.sector)
        medidas.umbral(lineaHelada, Estado.umbralHelada)
        // Al comparar: las alarmas y los huecos de los tres invernaderos (0 = todos)
        // 360 px: lo que ocupa más o menos la etiqueta más larga («⚠ Sensor sin datos · Inv. 2 · Hoy 1:17»)
        root.listaAlarmas = medidas.alarmas(comparar.checked ? 0 : Estado.invernadero, 360 / Math.max(800, grafica.plotArea.width))
        root.listaHuecos = medidas.huecos(comparar.checked ? 0 : Estado.invernadero, variable1.currentIndex,
                                          comparar.checked ? -1 : variable2.currentIndex, root.sector)
    }
    Component.onCompleted: { medidas.ponerUltimos(10); root.repintar() }
    Connections {
        target: medidas
        function onNuevaMedida() { root.repintar() }
        function onRangoCambiado() { root.repintar() }
    }
    Connections {
        target: Estado
        function onInvernaderoChanged() { root.repintar() }
    }
    Connections {
        target: consignas
        function onCambiado() { root.repintar() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.margen

        Label {
            text: "Tendencias e históricos · " + Estado.nombres[Estado.invernadero - 1] + " · " + medidas.textoRango
            font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto
        }

        RowLayout {
            Layout.fillWidth: true
            // Rango de tiempo: botones excluyentes (solo uno marcado) · RF-08
            Repeater {
                model: ["10 min", "1 hora", "24 horas", "7 días", "A medida"]
                Button {
                    text: modelData
                    checkable: true
                    autoExclusive: true
                    checked: index === 0
                    font.pixelSize: Style.tamTexto
                    Layout.preferredWidth: 160
                    Layout.preferredHeight: Style.altoBoton
                    // «A medida» pide los días en un diálogo; los demás son «los últimos N minutos»
                    onClicked: modelData === "A medida" ? dialogoRango.open()
                                                        : medidas.ponerUltimos([10, 60, 24 * 60, 7 * 24 * 60][index])
                }
            }
            Item { Layout.fillWidth: true }
            Switch {
                id: comparar
                text: "Comparar invernaderos"
                font.pixelSize: Style.tamEtiqueta
                onToggled: root.repintar()
            }
        }

        RowLayout {
            spacing: Style.separacion
            // Leyenda: qué variable va en cada eje (dos ejes con unidades distintas).
            // Al comparar invernaderos solo se ve la variable del eje izquierdo.
            Item { width: 36; height: Style.altoBoton; visible: !comparar.checked; Trazo { color: Style.azul; tipo: 0 } }
            ComboBox {
                id: variable1
                model: medidas.variables
                currentIndex: 0
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredWidth: 320
                Layout.preferredHeight: Style.altoBoton
                onActivated: root.repintar()
            }
            Label { text: "eje izquierdo"; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec }
            Item { width: 36; height: Style.altoBoton; Layout.leftMargin: Style.margen; visible: !comparar.checked; Trazo { color: Style.lineaHumedad; tipo: 1 } }
            ComboBox {
                id: variable2
                visible: !comparar.checked
                model: medidas.variables
                currentIndex: 4
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredWidth: 320
                Layout.preferredHeight: Style.altoBoton
                onActivated: root.repintar()
            }
            Label { text: "eje derecho"; visible: !comparar.checked; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec }
            // Selector de sector (para la humedad del suelo)
            Label { text: "Sector:"; font.pixelSize: Style.tamEtiqueta; Layout.leftMargin: Style.margen }
            Repeater {
                model: [1, 2, 3]
                BotonSeleccion {
                    text: "S" + modelData
                    Layout.preferredWidth: 64
                    Layout.preferredHeight: Style.altoBoton
                    seleccionado: root.sector === modelData
                    onClicked: { root.sector = modelData; root.repintar() }
                }
            }
            Item { Layout.fillWidth: true }
            // CU3: después de ver la gráfica, José Luis va a cambiar el riego del sector.
            // Se abre Programación con ese riego ya seleccionado (push con propiedades, como en la agenda).
            Button {
                text: "Ir a programación del sector " + root.sector + " ›"
                font.pixelSize: Style.tamEtiqueta
                Layout.preferredHeight: Style.altoBoton
                onClicked: root.StackView.view.push("qrc:/ProgramacionRiego.qml", { sectorInicial: root.sector })
            }
        }

        // Leyenda al comparar: un color y un trazo por invernadero
        RowLayout {
            visible: comparar.checked
            spacing: Style.separacion
            Repeater {
                model: 3
                RowLayout {
                    spacing: 8
                    Layout.rightMargin: Style.margen
                    Item { width: 36; height: 24; Trazo { color: root.colores[index]; tipo: index } }
                    Label { text: Estado.nombres[index]; font.pixelSize: Style.tamEtiqueta; color: root.colores[index] }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Style.blanco
            border.color: Style.borde

            GraphsView {
                id: grafica
                anchors.fill: parent
                anchors.margins: Style.separacion
                marginTop: 80                     // sitio para las etiquetas de las alarmas (3 filas)

                // Grises (ISA-101): el color se deja para las líneas y las alarmas
                theme: GraphsTheme {
                    colorScheme: GraphsTheme.ColorScheme.Light
                    backgroundColor: Style.blanco
                    plotAreaBackgroundColor: Style.blanco
                    labelTextColor: Style.texto
                    labelFont.pixelSize: Style.tamEtiqueta
                    axisXLabelFont.pixelSize: Style.tamEtiqueta
                    axisYLabelFont.pixelSize: Style.tamEtiqueta
                    grid.mainColor: Style.gris
                    grid.subColor: Style.gris
                    axisX.mainColor: Style.textoSec
                    axisY.mainColor: Style.textoSec
                }

                // Eje de tiempo: lo marca «medidas» (últimos N minutos o días a medida)
                axisX: DateTimeAxis {
                    id: ejeTiempo
                    min: medidas.desde
                    max: medidas.hasta
                    labelFormat: medidas.formatoHora
                    tickCount: medidas.marcasTiempo
                    subGridVisible: false
                }
                // Eje izquierdo: variable 1
                axisY: ValueAxis {
                    id: ejeIzquierdo
                    min: root.minimos[variable1.currentIndex]
                    max: root.maximos[variable1.currentIndex]
                    tickInterval: root.divisiones[variable1.currentIndex]
                    subGridVisible: false
                    labelFormat: "%.0f"
                }

                // Variable 1 del invernadero elegido (línea continua)
                LineSeries {
                    id: serie1
                    visible: !comparar.checked
                    color: Style.azul
                    width: 3
                }
                // Variable 2 (discontinua, en el eje derecho)
                LineSeries {
                    id: serie2
                    visible: !comparar.checked
                    color: Style.lineaHumedad
                    width: 2
                    strokeStyle: LineSeries.StrokeStyle.DashLine
                    axisY: ValueAxis {
                        visible: !comparar.checked
                        alignment: Qt.AlignRight
                        min: root.minimos[variable2.currentIndex]
                        max: root.maximos[variable2.currentIndex]
                        tickInterval: root.divisiones[variable2.currentIndex]
                        gridVisible: false
                        subGridVisible: false
                        labelFormat: "%.0f"
                    }
                }
                // Umbral de helada (el de Consignas): solo si se ve la temperatura interior
                LineSeries {
                    id: lineaHelada
                    visible: variable1.currentIndex === 0
                    color: Style.rojo
                    width: 1
                    strokeStyle: LineSeries.StrokeStyle.DashLine
                }
                // Comparar: la variable 1 de los tres invernaderos
                LineSeries { id: comparar1; visible: comparar.checked; color: root.colores[0]; width: 3 }
                LineSeries { id: comparar2; visible: comparar.checked; color: root.colores[1]; width: 3; strokeStyle: LineSeries.StrokeStyle.DashLine }
                LineSeries { id: comparar3; visible: comparar.checked; color: root.colores[2]; width: 3; strokeStyle: LineSeries.StrokeStyle.DashLine; dashPattern: [1, 2] }
            }

            // Aviso cuando todavía no hay medidas en el rango
            Label {
                anchors.centerIn: parent
                visible: serie1.count === 0 && !comparar.checked
                text: "Sin medidas en este rango. Se toma una cada 10 s mientras la aplicación está abierta."
                font.pixelSize: Style.tamTexto
                color: Style.textoSec
            }

            // Tramos sin datos: franja gris con texto abajo (gris, no rojo: no es una alarma).
            // Se ve aunque la línea de otro invernadero pase por encima.
            Repeater {
                model: root.listaHuecos
                Item {
                    x: grafica.x + grafica.plotArea.x + modelData.desde * grafica.plotArea.width
                    y: grafica.y + grafica.plotArea.y
                    width: Math.max(2, (modelData.hasta - modelData.desde) * grafica.plotArea.width)
                    height: grafica.plotArea.height
                    // fondo semitransparente: las líneas se siguen viendo debajo
                    Rectangle { anchors.fill: parent; color: Style.grisClaro; opacity: 0.6 }
                    // Texto en vertical para que quepa aunque la franja sea estrecha
                    Label {
                        anchors.centerIn: parent
                        visible: parent.width > 22
                        rotation: -90
                        text: modelData.texto
                        font.pixelSize: Style.tamEtiqueta
                        color: Style.texto
                    }
                }
            }

            // Marcas de las alarmas del historial: línea roja + etiqueta.
            // Cada etiqueta va en la fila que le da C++ (medidas.alarmas) para que no se monten;
            // si no cabe en ninguna, es solo «⚠».
            // Al pasar el ratón (o tocarla) enseña su ficha.
            Repeater {
                model: root.listaAlarmas
                Item {
                    id: marca
                    x: grafica.x + grafica.plotArea.x + modelData.pos * grafica.plotArea.width
                    y: grafica.y + grafica.plotArea.y - 72 + modelData.fila * 24
                    width: 1
                    height: grafica.plotArea.height + 72 - modelData.fila * 24
                    z: ficha.visible ? 10 : 0                                   // la ficha abierta, por encima de las demás marcas
                    Rectangle { x: -1; width: 3; height: parent.height; color: Style.rojo }
                    // la etiqueta va a la izquierda de la línea si no cabe a la derecha
                    Rectangle {
                        id: etiqueta
                        x: modelData.izquierda ? -width - 6 : 6
                        width: textoMarca.implicitWidth + 12
                        height: textoMarca.implicitHeight + 4
                        color: Style.rojo
                        radius: 4
                        Label { id: textoMarca; anchors.centerIn: parent; color: Style.blanco; font.pixelSize: Style.tamEtiqueta; text: !modelData.completa ? "⚠" : "⚠ " + modelData.titulo + (comparar.checked ? " · Inv. " + modelData.inv : "") + " · " + modelData.cuando }
                    }
                    MouseArea {
                        id: zonaMarca
                        x: -12
                        width: etiqueta.width + 24
                        height: parent.height
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ficha.fija = !ficha.fija
                    }

                    // Ficha de la alarma (a la izquierda si la marca está muy a la derecha)
                    Rectangle {
                        id: ficha
                        property bool fija: false
                        visible: zonaMarca.containsMouse || fija
                        z: 2
                        x: modelData.pos > 0.6 ? -width - 8 : 8
                        y: etiqueta.height + 8
                        width: 460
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
                            Label { text: "⚠ Alarma: " + modelData.titulo + " · " + Estado.nombres[modelData.inv - 1]; font.pixelSize: Style.tamTexto; font.bold: true; color: Style.rojo }
                            Label { text: modelData.cuando + " · " + modelData.que; font.pixelSize: Style.tamEtiqueta; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Label { text: "Estado: " + modelData.estado + (modelData.quien !== "" ? " · " + modelData.quien : ""); font.pixelSize: Style.tamEtiqueta }
                            Label { text: modelData.detalle; visible: modelData.detalle !== ""; font.pixelSize: Style.tamEtiqueta; color: Style.textoSec; wrapMode: Text.WordWrap; Layout.fillWidth: true }
                            Button {
                                text: "Ver en el historial ›"
                                font.pixelSize: Style.tamEtiqueta
                                Layout.preferredHeight: Style.altoBoton
                                onClicked: root.StackView.view.push("qrc:/Historial.qml")
                            }
                        }
                    }
                }
            }
        }
    }

    // Rango a medida (RF-08): de un día a otro de los guardados (7 días)
    Confirmacion {
        id: dialogoRango
        width: 480
        title: "Rango a medida"
        textoAceptar: "Aplicar"
        onAccepted: medidas.ponerDias(desdeDia.currentIndex, hastaDia.currentIndex)
        GridLayout {
            columns: 2
            columnSpacing: Style.margen
            rowSpacing: Style.separacion
            Label { text: "Desde"; font.pixelSize: Style.tamEtiqueta }
            ComboBox { id: desdeDia; model: medidas.dias; currentIndex: 6; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: 240 }
            Label { text: "Hasta"; font.pixelSize: Style.tamEtiqueta }
            ComboBox { id: hastaDia; model: medidas.dias; currentIndex: 0; font.pixelSize: Style.tamEtiqueta; Layout.preferredWidth: 240 }
        }
    }
}
