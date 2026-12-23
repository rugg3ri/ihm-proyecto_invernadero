import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "estilo"

// Programación del riego · Contenedor E3 «Programación del riego» · Solo PC · RF-07, CU4
// Calendario semanal del invernadero elegido: una fila por sector, una columna por día.
// Los datos salen de C++ (programacion, guardado en programa.csv). Panel «Editar programa» a la derecha.
Rectangle {
    id: root
    property string titulo: "Programación del riego"
    color: Style.fondo

    readonly property var dias: ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]
    readonly property int inv: Estado.invernadero

    // Lo que se está editando
    property int idSel: -1                   // bloque del calendario elegido (-1: ninguno)
    property int diaSel: 0                   // su día (0 = lunes)
    property string textoSel: ""             // "Riego · S1 · Lunes · 7:30 · 25 min"
    property bool modoNuevo: false           // true: creando un riego o abonado nuevo
    property string tipoSel: "Riego"
    property int sectorSel: 0                // 0, 1 o 2
    property string guardado: ""             // mensaje tras guardar
    readonly property bool editando: idSel >= 0 || modoNuevo
    // Desde Tendencias llega el sector: se elige su primer riego
    property int sectorInicial: 0

    // Días en los que va el programa: al crear, los marcados; al editar, el del bloque
    readonly property var diasSel: modoNuevo ? [dL.checked, dM.checked, dX.checked, dJ.checked, dV.checked, dS.checked, dD.checked]
                                             : [diaSel === 0, diaSel === 1, diaSel === 2, diaSel === 3, diaSel === 4, diaSel === 5, diaSel === 6]
    readonly property bool algunDia: diasSel.indexOf(true) >= 0
    readonly property string horaTxt: horaH.value + ":" + (horaM.value < 10 ? "0" : "") + horaM.value
    // Con qué se solapa ("" si con nada). Lo calcula C++; se repite si cambia el calendario.
    readonly property string solapeCon: editando && programacion.calendario
                                        ? programacion.solape(inv, sectorSel + 1, horaH.value, horaM.value, duracion.value, diasSel, idSel) : ""

    // Elegir un bloque: se cargan sus datos en el panel
    signal seleccionar(int id)
    onSeleccionar: (id) => {
        const b = programacion.bloque(id)
        if (b.id < 0) return
        idSel = b.id; diaSel = b.dia; textoSel = b.texto
        modoNuevo = false; guardado = ""
        tipoSel = b.tipo; sectorSel = b.sector - 1
        horaH.value = b.hora; horaM.value = b.minuto; duracion.value = b.minutos
    }
    Component.onCompleted: if (sectorInicial > 0) seleccionar(programacion.primero(inv, sectorInicial).id)

    // Al cambiar de invernadero arriba, se deja de editar
    Connections {
        target: Estado
        function onInvernaderoChanged() { root.idSel = -1; root.modoNuevo = false; root.guardado = "" }
    }

    // Bloque del calendario (riego o abonado). Lleva el tipo escrito, no solo el color (RNF-03).
    component Bloque: Button {
        id: bloque
        property string tipo: "Riego"        // "Riego" o "Abonado"
        property string texto: ""            // "7:30 · 25 min"
        property bool marcado: false         // lo marca quien lo usa
        focusPolicy: Qt.NoFocus
        Layout.fillWidth: true
        Layout.preferredHeight: 64

        contentItem: Label {
            text: bloque.tipo + "\n" + bloque.texto
            font.pixelSize: Style.tamEtiqueta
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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.margen
        spacing: Style.separacion

        RowLayout {
            spacing: Style.separacion
            Label { text: "Programación del riego · " + Estado.nombres[root.inv - 1]; font.pixelSize: Style.tamTitulo; font.bold: true; color: Style.texto; Layout.rightMargin: Style.margen }
            // leyenda: color + palabra
            Rectangle { width: 24; height: 24; radius: 4; color: Style.azulClaro; border.color: Style.azul }
            Label { text: "Riego"; font.pixelSize: Style.tamEtiqueta }
            Rectangle { width: 24; height: 24; radius: 4; color: Style.moradoClaro; border.color: Style.morado; Layout.leftMargin: Style.separacion }
            Label { text: "Abonado"; font.pixelSize: Style.tamEtiqueta }
            Item { Layout.fillWidth: true }
            // En manual el programa no se aplica: se dice aquí también
            Label {
                visible: Estado.manual
                text: "✋ En manual: este programa no se aplica"
                font.pixelSize: Style.tamEtiqueta
                font.bold: true
                color: Style.ambar
            }
        }

        // Sin sesión de ingeniero: se ve, pero no se cambia (RF-09)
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
                    text: "🔒 Solo el ingeniero puede cambiar la programación. Ahora: " + (Estado.usuario === "" ? "sin sesión" : Estado.usuario + " (" + Estado.perfil + ")") + "."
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
            Layout.fillHeight: true
            spacing: Style.margen

            // ── Calendario ──────────────────────────────────────────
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

                    // 3 sectores × (nombre + 7 días)
                    Repeater {
                        model: 3 * 8
                        Rectangle {
                            id: celda
                            readonly property int fila: Math.floor(index / 8)       // sector - 1
                            readonly property int col: index % 8                    // 0: nombre; 1-7: días
                            Layout.preferredWidth: col === 0 ? 100 : -1
                            Layout.fillWidth: col !== 0
                            Layout.fillHeight: true
                            border.color: Style.borde
                            color: col === 0 ? Style.fondo : Style.blanco
                            clip: true

                            Label {
                                visible: celda.col === 0
                                anchors.centerIn: parent
                                text: "S" + (celda.fila + 1)
                                font.pixelSize: Style.tamTexto
                                font.bold: true
                            }

                            // los riegos y abonados de ese día, por hora
                            ColumnLayout {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 6
                                spacing: 6
                                Repeater {
                                    model: celda.col === 0 ? [] : programacion.calendario[root.inv - 1][celda.fila][celda.col - 1]
                                    Bloque {
                                        tipo: modelData.tipo
                                        texto: modelData.hora + " · " + modelData.minutos + " min"
                                        marcado: root.idSel === modelData.id
                                        onClicked: root.seleccionar(modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ── Panel Editar programa ───────────────────────────────
            Tarjeta {
                enabled: Estado.ingeniero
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
                        : root.idSel < 0 ? "Pulsa un riego o un abonado del calendario para cambiarlo o borrarlo, o crea uno nuevo."
                        : "Seleccionado: " + root.textoSel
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

                    Label { text: "Hora de inicio (hora : minutos)"; font.pixelSize: Style.tamEtiqueta }
                    RowLayout {
                        spacing: 6
                        SpinBox { id: horaH; from: 0; to: 23; value: 8; editable: true; font.pixelSize: Style.tamTexto; Layout.preferredHeight: Style.altoBoton }
                        Label { text: ":"; font.pixelSize: Style.tamTexto; font.bold: true }
                        SpinBox { id: horaM; from: 0; to: 59; stepSize: 5; value: 0; editable: true; font.pixelSize: Style.tamTexto; Layout.preferredHeight: Style.altoBoton }
                    }

                    Label { text: "Duración (min)"; font.pixelSize: Style.tamEtiqueta }
                    SpinBox {
                        id: duracion
                        from: 5; to: 120; stepSize: 5; value: 20
                        editable: true
                        font.pixelSize: Style.tamTexto
                        Layout.preferredHeight: Style.altoBoton
                    }

                    Label { text: "Días"; font.pixelSize: Style.tamEtiqueta }
                    // Al editar, el día es el del bloque; al crear, se eligen
                    Label {
                        visible: !root.modoNuevo
                        text: root.dias[root.diaSel]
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
                    visible: root.solapeCon !== ""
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
                        text: "⚠ No se puede guardar: se solapa con «" + root.solapeCon + "». Cambia la hora, la duración o los días."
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
                    onClicked: { root.idSel = -1; root.guardado = ""; root.modoNuevo = true; root.tipoSel = "Riego"; dL.checked = dM.checked = dX.checked = dJ.checked = dV.checked = dS.checked = dD.checked = false }
                }
                Button {
                    text: "+ Nuevo abonado"; Layout.fillWidth: true; Layout.preferredHeight: Style.altoBoton; font.pixelSize: Style.tamTexto
                    onClicked: { root.idSel = -1; root.guardado = ""; root.modoNuevo = true; root.tipoSel = "Abonado"; dL.checked = dM.checked = dX.checked = dJ.checked = dV.checked = dS.checked = dD.checked = false }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    // Borrar: solo con un bloque elegido, lejos de Guardar
                    Button {
                        visible: root.idSel >= 0
                        text: "Borrar"
                        font.pixelSize: Style.tamTexto
                        Layout.preferredWidth: 120
                        Layout.preferredHeight: Style.altoBoton
                        onClicked: confirmarBorrar.open()
                    }
                    Item { Layout.fillWidth: true }
                    Button { text: "Descartar"; font.pixelSize: Style.tamTexto; Layout.preferredWidth: 150; Layout.preferredHeight: Style.altoBoton; enabled: root.editando; onClicked: { root.idSel = -1; root.modoNuevo = false } }
                    Button {
                        text: "Guardar"
                        font.pixelSize: Style.tamTexto
                        Layout.preferredWidth: 150
                        Layout.preferredHeight: Style.altoBoton
                        highlighted: true
                        enabled: root.editando && root.algunDia && root.solapeCon === ""
                        onClicked: confirmarGuardar.open()
                    }
                }
            }
        }
    }

    // Confirmación al guardar, con lo que cambia
    Confirmacion {
        id: confirmarGuardar
        readonly property string resumen: root.tipoSel + " · S" + (root.sectorSel + 1) + " · " + root.horaTxt + " · " + duracion.value + " min"
        title: "¿Guardar el programa?"
        texto: (root.modoNuevo ? "Nuevo: " + resumen + "\nDías: " + (dL.checked ? "L " : "") + (dM.checked ? "M " : "") + (dX.checked ? "X " : "")
                                 + (dJ.checked ? "J " : "") + (dV.checked ? "V " : "") + (dS.checked ? "S " : "") + (dD.checked ? "D" : "")
                               : "Antes: " + root.textoSel + "\nAhora: " + resumen)
               + "\nSe aplicará en el " + Estado.nombres[root.inv - 1] + "."
        textoAceptar: "Guardar"
        onAccepted: {
            if (root.modoNuevo)
                programacion.anadir(root.inv, root.tipoSel, root.sectorSel + 1, horaH.value, horaM.value, duracion.value, root.diasSel)
            else
                programacion.cambiar(root.idSel, root.tipoSel, root.sectorSel + 1, horaH.value, horaM.value, duracion.value)
            root.guardado = "✓ Guardado (" + Estado.usuario + "): " + resumen
            root.idSel = -1
            root.modoNuevo = false
        }
    }

    // Confirmación al borrar
    Confirmacion {
        id: confirmarBorrar
        title: "¿Borrar este programa?"
        texto: root.textoSel + "\nDejará de aplicarse en el " + Estado.nombres[root.inv - 1] + "."
        textoAceptar: "Borrar"
        peligro: true
        onAccepted: {
            programacion.borrar(root.idSel)
            root.guardado = "✓ Borrado (" + Estado.usuario + "): " + root.textoSel
            root.idSel = -1
        }
    }
}
