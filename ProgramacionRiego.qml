import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Programación del riego · Contenedor E3 «Programación del riego» · Solo PC · RF-07, CU4
// Calendario semanal: una fila por sector, una columna por día. Panel «Editar programa» a la derecha.
Rectangle {
    id: root
    property string titulo: "Programación del riego"
    color: Style.fondo

    readonly property var dias: ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]

    // Programa de cada sector (3 sectores, como en el Detalle). Datos fijos de los bocetos.
    // Cada día puede tener un riego y/o un abonado ("" = no hay nada ese día).
    property var programa: [
        { sector: "S1", riego:   ["7:30\n25 min", "", "", "", "", "", ""],
                        abonado: ["", "", "8:00\n15 min", "", "", "", ""] },
        { sector: "S2", riego:   ["9:30\n30 min", "", "8:00\n30 min", "", "", "", ""],
                        abonado: ["", "", "", "", "9:00\n15 min", "", ""] },
        { sector: "S3", riego:   ["11:00\n20 min", "", "", "", "", "", ""],
                        abonado: ["", "", "", "10:30\n20 min", "", "", ""] }
    ]

    // Bloque del calendario (riego o abonado). Lleva el tipo escrito, no solo el color (RNF-03).
    component Bloque: Button {
        id: bloque
        property string tipo: "Riego"        // "Riego" o "Abonado"
        property string hora: ""             // "7:30\n25 min"
        property bool marcado: false         // lo marca quien lo usa
        visible: hora !== ""
        focusPolicy: Qt.NoFocus
        Layout.fillWidth: true
        Layout.preferredHeight: 72

        contentItem: Label {
            text: bloque.tipo + "\n" + bloque.hora.replace("\n", " · ")
            font.pixelSize: Style.tamEtiqueta
            font.bold: bloque.marcado
            color: Style.texto
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: Style.radio
            color: bloque.tipo === "Riego" ? Style.azulClaro : Style.moradoClaro
            border.width: bloque.marcado ? 4 : 1
            border.color: bloque.tipo === "Riego" ? Style.azul : Style.morado
        }
    }

    // Lo que se ha pulsado (se enseña en el panel). Desde Tendencias llega ya puesto.
    property string seleccion: ""
    property bool modoNuevo: false           // true: creando un riego o abonado nuevo
    property string tipoSel: seleccion.indexOf("Abonado") === 0 ? "Abonado" : "Riego"
    property int sectorSel: seleccion.indexOf("S2") >= 0 ? 1 : seleccion.indexOf("S3") >= 0 ? 2 : 0
    property string guardado: ""             // mensaje tras guardar
    readonly property bool editando: seleccion !== "" || modoNuevo

    // Solape (sin lógica real: se mira en los datos fijos): un riego o abonado nuevo del mismo
    // sector, a la misma hora y en un día que ya tiene uno → no se puede guardar.
    readonly property string horaTxt: horaSel.currentText + "\n"
    readonly property var filaSel: programa[sectorSel]
    readonly property bool algunDia: dL.checked || dM.checked || dX.checked || dJ.checked || dV.checked || dS.checked || dD.checked
    readonly property bool solape: modoNuevo && (
        (dL.checked && (filaSel.riego[0].indexOf(horaTxt) === 0 || filaSel.abonado[0].indexOf(horaTxt) === 0)) ||
        (dM.checked && (filaSel.riego[1].indexOf(horaTxt) === 0 || filaSel.abonado[1].indexOf(horaTxt) === 0)) ||
        (dX.checked && (filaSel.riego[2].indexOf(horaTxt) === 0 || filaSel.abonado[2].indexOf(horaTxt) === 0)) ||
        (dJ.checked && (filaSel.riego[3].indexOf(horaTxt) === 0 || filaSel.abonado[3].indexOf(horaTxt) === 0)) ||
        (dV.checked && (filaSel.riego[4].indexOf(horaTxt) === 0 || filaSel.abonado[4].indexOf(horaTxt) === 0)) ||
        (dS.checked && (filaSel.riego[5].indexOf(horaTxt) === 0 || filaSel.abonado[5].indexOf(horaTxt) === 0)) ||
        (dD.checked && (filaSel.riego[6].indexOf(horaTxt) === 0 || filaSel.abonado[6].indexOf(horaTxt) === 0)))

    // Botón de un día (L, M, X…) para los programas nuevos
    component Dia: Button {
        checkable: true
        focusPolicy: Qt.NoFocus
        Layout.preferredWidth: 52
        Layout.preferredHeight: Style.altoBoton
        font.pixelSize: Style.tamEtiqueta
        font.bold: checked
        palette.button: checked ? Style.azul : Style.blanco
        palette.buttonText: checked ? Style.blanco : Style.texto
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.margen

        // ── Calendario ──────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Style.separacion

            RowLayout {
                spacing: Style.separacion
                Label { text: "Programación del riego"; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto; Layout.rightMargin: Style.margen }
                // leyenda: color + palabra
                Rectangle { width: 24; height: 24; radius: 4; color: Style.azulClaro; border.color: Style.azul }
                Label { text: "Riego"; font.pixelSize: Style.tamEtiqueta }
                Rectangle { width: 24; height: 24; radius: 4; color: Style.moradoClaro; border.color: Style.morado; Layout.leftMargin: Style.separacion }
                Label { text: "Abonado"; font.pixelSize: Style.tamEtiqueta }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Style.blanco
                border.color: Style.borde

                GridLayout {
                    anchors.fill: parent
                    columns: 8
                    rowSpacing: 0
                    columnSpacing: 0

                    // cabecera
                    Rectangle {
                        Layout.preferredWidth: 100; Layout.preferredHeight: 56; color: Style.gris; border.color: Style.borde
                        Label { anchors.centerIn: parent; text: "Sector"; font.pixelSize: Style.tamEtiqueta; font.bold: true }
                    }
                    Repeater {
                        model: root.dias
                        Rectangle {
                            Layout.fillWidth: true; Layout.preferredHeight: 56; color: Style.gris; border.color: Style.borde
                            Label { anchors.centerIn: parent; text: modelData; font.pixelSize: Style.tamEtiqueta; font.bold: true }
                        }
                    }

                    // filas: un Repeater por sector y, dentro, uno por día
                    Repeater {
                        model: root.programa.length * 8
                        Rectangle {
                            id: celda
                            readonly property int fila: Math.floor(index / 8)
                            readonly property int col: index % 8
                            readonly property string dia: col === 0 ? "" : root.dias[col - 1]
                            readonly property string sector: root.programa[fila].sector
                            Layout.preferredWidth: col === 0 ? 100 : -1
                            Layout.fillWidth: col !== 0
                            Layout.fillHeight: true
                            border.color: Style.borde
                            color: col === 0 ? Style.fondo : Style.blanco

                            Label {
                                visible: celda.col === 0
                                anchors.centerIn: parent
                                text: celda.sector
                                font.pixelSize: Style.tamTexto
                                font.bold: true
                            }

                            // riego y abonado de ese día, uno debajo del otro
                            ColumnLayout {
                                visible: celda.col !== 0
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 6
                                spacing: 6
                                Bloque {
                                    tipo: "Riego"
                                    hora: celda.col === 0 ? "" : root.programa[celda.fila].riego[celda.col - 1]
                                    readonly property string clave: "Riego · " + celda.sector + " · " + celda.dia + " · " + hora.replace("\n", " · ")
                                    marcado: root.seleccion === clave
                                    onClicked: {
                                        root.seleccion = clave; root.modoNuevo = false; root.guardado = ""
                                        root.tipoSel = tipo; root.sectorSel = celda.fila
                                        horaSel.currentIndex = horaSel.find(hora.split("\n")[0])
                                        duracion.value = parseInt(hora.split("\n")[1])
                                    }
                                }
                                Bloque {
                                    tipo: "Abonado"
                                    hora: celda.col === 0 ? "" : root.programa[celda.fila].abonado[celda.col - 1]
                                    readonly property string clave: "Abonado · " + celda.sector + " · " + celda.dia + " · " + hora.replace("\n", " · ")
                                    marcado: root.seleccion === clave
                                    onClicked: {
                                        root.seleccion = clave; root.modoNuevo = false; root.guardado = ""
                                        root.tipoSel = tipo; root.sectorSel = celda.fila
                                        horaSel.currentIndex = horaSel.find(hora.split("\n")[0])
                                        duracion.value = parseInt(hora.split("\n")[1])
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── Panel Editar programa ───────────────────────────────
        Tarjeta {
            Layout.preferredWidth: 480
            Layout.maximumWidth: 480
            Layout.fillHeight: true
            titulo: root.modoNuevo ? "Nuevo " + root.tipoSel.toLowerCase() : "Editar programa"

            Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.pixelSize: Style.tamEtiqueta
                color: Style.textoSec
                text: root.modoNuevo ? "Elige tipo, sector, hora, duración y días."
                    : root.seleccion === "" ? "Pulsa un riego o un abonado del calendario para cambiarlo, o crea uno nuevo."
                    : "Seleccionado: " + root.seleccion
            }

            // Campos (los mismos para editar y para crear)
            ColumnLayout {
                visible: root.editando
                spacing: 6

                Label { text: "Tipo"; font.pixelSize: Style.tamEtiqueta }
                RowLayout {
                    spacing: 6
                    BotonSeleccion { text: "Riego";   Layout.preferredWidth: 140; seleccionado: root.tipoSel === "Riego";   onClicked: root.tipoSel = "Riego" }
                    BotonSeleccion { text: "Abonado"; Layout.preferredWidth: 140; seleccionado: root.tipoSel === "Abonado"; onClicked: root.tipoSel = "Abonado" }
                }

                Label { text: "Sector"; font.pixelSize: Style.tamEtiqueta }
                RowLayout {
                    spacing: 6
                    Repeater {
                        model: ["S1", "S2", "S3"]
                        BotonSeleccion { text: modelData; Layout.preferredWidth: 80; seleccionado: root.sectorSel === index; onClicked: root.sectorSel = index }
                    }
                }

                Label { text: "Hora de inicio"; font.pixelSize: Style.tamEtiqueta }
                ComboBox {
                    id: horaSel
                    model: ["7:30", "8:00", "9:00", "9:30", "10:30", "11:00"]
                    font.pixelSize: Style.tamTexto
                    Layout.preferredWidth: 200
                    Layout.preferredHeight: Style.altoBoton
                    Layout.bottomMargin: 6
                    // si llega un riego ya elegido (desde Tendencias), pone su hora
                    Component.onCompleted: if (root.seleccion !== "") currentIndex = find(root.seleccion.split(" · ")[3])
                }

                Label { text: "Duración (min)"; font.pixelSize: Style.tamEtiqueta }
                SpinBox {
                    id: duracion
                    from: 5; to: 60; stepSize: 5; value: 20
                    font.pixelSize: Style.tamTexto
                    Layout.preferredHeight: Style.altoBoton
                    Component.onCompleted: if (root.seleccion !== "") value = parseInt(root.seleccion.split(" · ")[4])
                }

                Label { text: "Días"; font.pixelSize: Style.tamEtiqueta }
                // Al editar, el día es el del bloque; al crear, se eligen
                Label {
                    visible: !root.modoNuevo
                    text: root.seleccion.split(" · ")[2] || ""
                    font.pixelSize: Style.tamTexto
                }
                RowLayout {
                    visible: root.modoNuevo
                    spacing: 4
                    Dia { id: dL; text: "L" }
                    Dia { id: dM; text: "M" }
                    Dia { id: dX; text: "X" }
                    Dia { id: dJ; text: "J" }
                    Dia { id: dV; text: "V" }
                    Dia { id: dS; text: "S" }
                    Dia { id: dD; text: "D" }
                }
            }

            // Por qué no se puede guardar (solape)
            Rectangle {
                visible: root.solape
                Layout.fillWidth: true
                Layout.preferredHeight: textoSolape.implicitHeight + 2 * Style.separacion
                color: Style.rojoClaro
                border.color: Style.rojo
                radius: Style.radio
                Label {
                    id: textoSolape
                    anchors.fill: parent
                    anchors.margins: Style.separacion
                    wrapMode: Text.WordWrap
                    text: "⚠ No se puede guardar: se solapa con otro riego o abonado del sector S" + (root.sectorSel + 1)
                          + " a las " + horaSel.currentText + " en uno de esos días. Cambia la hora o los días."
                    font.pixelSize: Style.tamEtiqueta
                    font.bold: true
                    color: Style.rojo
                }
            }

            Label {
                visible: root.guardado !== ""
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.guardado
                font.pixelSize: Style.tamEtiqueta
                font.bold: true
                color: Style.texto
            }

            Button {
                text: "+ Nuevo riego"; Layout.fillWidth: true; Layout.preferredHeight: Style.altoBoton; font.pixelSize: Style.tamTexto
                onClicked: { root.seleccion = ""; root.guardado = ""; root.modoNuevo = true; root.tipoSel = "Riego"; dL.checked = dM.checked = dX.checked = dJ.checked = dV.checked = dS.checked = dD.checked = false }
            }
            Button {
                text: "+ Nuevo abonado"; Layout.fillWidth: true; Layout.preferredHeight: Style.altoBoton; font.pixelSize: Style.tamTexto
                onClicked: { root.seleccion = ""; root.guardado = ""; root.modoNuevo = true; root.tipoSel = "Abonado"; dL.checked = dM.checked = dX.checked = dJ.checked = dV.checked = dS.checked = dD.checked = false }
            }

            Item { Layout.fillHeight: true }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                Button { text: "Descartar"; font.pixelSize: Style.tamTexto; Layout.preferredWidth: 180; Layout.preferredHeight: Style.altoBoton; enabled: root.editando; onClicked: { root.seleccion = ""; root.modoNuevo = false } }
                Button {
                    text: "Guardar"
                    font.pixelSize: Style.tamTexto
                    Layout.preferredWidth: 180
                    Layout.preferredHeight: Style.altoBoton
                    highlighted: true
                    enabled: !root.solape && (root.seleccion !== "" || (root.modoNuevo && root.algunDia))
                    onClicked: confirmarGuardar.open()
                }
            }
        }
    }

    // Confirmación al guardar, con lo que cambia
    Confirmacion {
        id: confirmarGuardar
        readonly property string resumen: root.tipoSel + " · S" + (root.sectorSel + 1) + " · " + horaSel.currentText + " · " + duracion.value + " min"
        title: "¿Guardar el programa?"
        texto: root.modoNuevo ? "Nuevo: " + resumen + "\nDías: " + (dL.checked ? "L " : "") + (dM.checked ? "M " : "") + (dX.checked ? "X " : "")
                                 + (dJ.checked ? "J " : "") + (dV.checked ? "V " : "") + (dS.checked ? "S " : "") + (dD.checked ? "D" : "")
                              : "Antes: " + root.seleccion + "\nAhora: " + resumen
        textoAceptar: "Guardar"
        onAccepted: {
            root.guardado = "✓ Guardado (" + Estado.usuario + "): " + resumen
            root.seleccion = ""
            root.modoNuevo = false
        }
    }
}
