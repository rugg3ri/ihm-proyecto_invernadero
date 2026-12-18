// Estado compartido por todas las pantallas (sin lógica real: valores fijos).
// Es un singleton como Style: se usa con  import "estilo"  →  Estado.<propiedad>
// Así, si una pantalla cambia el invernadero, el modo o la alarma, todas lo ven a la vez.
pragma Singleton
import QtQuick

QtObject {
    property int invernadero: 2                 // 1, 2 o 3 (el seleccionado)

    // ── Modo de cada invernadero (datos de ejemplo: el 3 está en manual) ──
    property bool manual1: false
    property bool manual2: false
    property bool manual3: true
    readonly property bool manual: invernadero === 1 ? manual1 : invernadero === 2 ? manual2 : manual3
    // Tiempo en manual (fijo): el 3 lleva más de 2 horas → aviso
    readonly property string tiempoManual: invernadero === 3 ? "2 h 15 min" : "1 min"
    readonly property bool masDeDosHoras: manual && invernadero === 3

    // ── Alarma de helada del invernadero 2 (CU2) ──
    // 0 = sin alarmas · 1 = activa · 2 = reconocida (sigue la helada) · 3 = resuelta sin reconocer
    property int alarma: 1
    property bool silenciada: false
    property string reconocidaPor: ""
    readonly property bool helada: alarma === 1 || alarma === 2          // la helada sigue
    readonly property bool heladaAqui: helada && invernadero === 2       // y es el invernadero que se ve

    // ── Usuario (RF-09) ── "" = sin sesión
    // En el panel de la caseta trabaja Antonio; en el PC de la oficina, José Luis
    property string usuario: Style.panel ? "Antonio" : "José Luis"
    readonly property bool ingeniero: usuario === "José Luis"
    readonly property string perfil: usuario === "" ? "" : ingeniero ? "Ingeniero" : "Operario"

    readonly property var nombres: ["Inv. 1 · Tomate", "Inv. 2 · Pimiento", "Inv. 3 · Tomate"]
}
