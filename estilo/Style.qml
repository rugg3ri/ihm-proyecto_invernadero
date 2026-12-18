// Estilo común: todos los colores y medidas salen de aquí.
// Se usa con: import "estilo"  →  Style.<propiedad>
pragma Singleton
import QtQuick

QtObject {
    // Plataforma: false = PC de oficina (1920×1080), true = panel de la caseta (1024×600)
    // Se cambia con F2. Es lo único de Style que no es readonly.
    property bool panel: false
    readonly property int anchoVentana: panel ? 1024 : 1920
    readonly property int altoVentana:  panel ? 600  : 1080

    // Colores
    readonly property color fondo:      "#F4F6F8"   // fondo de la ventana
    readonly property color blanco:     "#FFFFFF"   // menú y botones
    readonly property color gris:       "#E8EDF1"   // franjas sin alarma / automático
    readonly property color borde:      "#C5CDD3"
    readonly property color texto:      "#1B2329"
    readonly property color textoSec:   "#4A5761"
    readonly property color azul:       "#1F5F8B"   // botón del menú seleccionado
    readonly property color rojo:       "#B00020"   // alarma crítica
    readonly property color verde:      "#1E6B3A"   // sin alarmas
    readonly property color ambar:      "#8A5A00"   // MODO MANUAL
    readonly property color morado:     "#6B46C1"   // abonado
    readonly property color moradoClaro: "#EEE8F8"
    readonly property color azulClaro:  "#E3EEF9"   // riego
    readonly property color grisClaro:  "#D5DCE1"   // mandos desactivados
    readonly property color rojoClaro:  "#FBE9EC"   // fondo de lo que está en alarma
    readonly property color ambarClaro: "#FFF4DC"   // fondo de avisos (orden enviada, 2 h en manual)
    readonly property color sombra:     "#80000000" // fondo oscuro detrás de la ventana de alarma
    readonly property color lineaHumedad: "#1B2329" // gráfica: humedad del suelo (discontinua)

    // Medidas (px) · RNF-03: valores 32, etiquetas 18, botones para guantes
    readonly property int altoAlarmas:  72
    readonly property int altoFila:     72   // fila de invernaderos
    readonly property int anchoMenu:    panel ? 190 : 240
    readonly property int altoBoton:    56
    readonly property int margen:       panel ? 12 : 24
    readonly property int separacion:   12
    readonly property int radio:        8

    // Tipografía
    readonly property int tamValor:     32
    readonly property int tamTitulo:    24
    readonly property int tamTexto:     20
    readonly property int tamEtiqueta:  18
}
