// Estado compartido por todas las pantallas: lee el simulador y el Supervisor (C++).
// Es un singleton como Style: se usa con  import "estilo"  →  Estado.<propiedad>
// Así, si una pantalla cambia el invernadero, el modo o la alarma, todas lo ven a la vez.
pragma Singleton
import QtQuick

QtObject {
    property int invernadero: 2                 // 1, 2 o 3 (el seleccionado)

    // ── Simulador ── CAMBIO SIMULADOR
    // inv1, inv2 e inv3 los crea main.cpp con setContextProperty.
    // Las pantallas NO usan inv1, inv2 ni inv3: todo pasa por Estado.
    // sim es el simulador del invernadero que se está viendo.
    readonly property var sim: invernadero === 1 ? inv1 : invernadero === 2 ? inv2 : inv3
    readonly property var sims: [inv1, inv2, inv3]          // para la Vista general (los 3 a la vez)

    // ── Datos del invernadero que se ve, ya con formato (coma decimal y unidad) ──
    readonly property var es: Qt.locale("es_ES")
    readonly property bool sensorOk: sim.sensorTempOk
    readonly property string tInterior: sensorOk ? sim.tempInterior.toLocaleString(es, 'f', 1) + " °C" : "-- °C"
    readonly property string tExterior: sim.tempExterior.toLocaleString(es, 'f', 1) + " °C"
    readonly property string hAire: Math.round(sim.humedadInterior) + " %"
    readonly property string radiacion: Math.round(sim.radiacion) + " W/m²"

    // Tendencia de la temperatura interior: se compara con la de hace 10 s
    property real tAnterior: sim.tempInterior
    readonly property real diferencia: sim.tempInterior - tAnterior
    readonly property string tendencia: !sensorOk ? "" : diferencia > 0.2 ? "↑ Subiendo" : diferencia < -0.2 ? "↓ Bajando" : "→ Estable"
    property Timer relojTendencia: Timer {
        interval: 10000; running: true; repeat: true
        onTriggered: Estado.tAnterior = Estado.sim.tempInterior
    }
    onInvernaderoChanged: tAnterior = sim.tempInterior

    // ── Modo de cada invernadero (lo dice el simulador) ──
    readonly property bool manual1: inv1.manual
    readonly property bool manual2: inv2.manual
    readonly property bool manual3: inv3.manual

    readonly property bool manual: invernadero === 1 ? manual1 : invernadero === 2 ? manual2 : manual3

    // Tiempo en manual (lo cuenta el Supervisor en C++): pasadas 2 horas → aviso
    readonly property string tiempoManual: supervisor.tiemposManual[invernadero - 1]
    readonly property bool masDeDosHoras: manual && supervisor.minutosManual[invernadero - 1] >= 120

    // ── Alarmas (las decide el Supervisor en C++) ──
    // Alarma principal: 0 = sin alarmas · 1 = activa · 2 = reconocida · 3 = resuelta sin reconocer
    readonly property int alarma: supervisor.estado
    readonly property bool silenciada: supervisor.silenciada
    readonly property string reconocidaPor: supervisor.reconocidaPor
    readonly property bool heladaAqui: supervisor.heladas[invernadero - 1]   // helada en el invernadero que se ve
    readonly property int umbralHelada: consignas.valores[invernadero - 1].helada   // °C (Consignas de clima)

    // ── Usuario (RF-09) ── "" = sin sesión
    // En el panel de la caseta trabaja Antonio; en el PC de la oficina, José Luis
    property string usuario: Style.panel ? "Antonio" : "José Luis"
    readonly property bool ingeniero: usuario === "José Luis"
    readonly property string perfil: usuario === "" ? "" : ingeniero ? "Ingeniero" : "Operario"
    // El historial apunta quién hace cada cosa
    property Binding usuarioHistorial: Binding { target: historial; property: "usuario"; value: Estado.usuario }

    readonly property var nombres: ["Inv. 1 · Tomate", "Inv. 2 · Pimiento", "Inv. 3 · Tomate"]
}
