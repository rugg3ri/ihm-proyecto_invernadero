// SIMULADOR PROVISIONAL · NO ES EL DEL PROFESOR (ver simuladorinvernadero.h)
#include "simulador_invernadero.h"
#include <QRandomGenerator>

SimuladorInvernadero::SimuladorInvernadero(int numero, QObject *parent)
    : QObject(parent), m_numero(numero)
{
    // Valores de partida algo distintos en cada invernadero
    m_tempExterior = 12;
    m_tempInterior = 19 + numero;
    m_suelo[0] = 60 + numero;
    m_suelo[1] = 55 + numero;
    m_suelo[2] = 58 + numero;

    connect(&m_reloj, &QTimer::timeout, this, &SimuladorInvernadero::paso);
    m_reloj.start(1000);
}

// ── Modo ────────────────────────────────────────────────────────────────
void SimuladorInvernadero::ponerManual(bool manual)
{
    if (m_manual == manual) return;
    m_manual = manual;
    emit modoCambiado();
}

// ── Órdenes ─────────────────────────────────────────────────────────────
// Cada orden se aplica 1,5 s después, como haría un equipo real.
void SimuladorInvernadero::ordenBomba(bool encender)
{
    QTimer::singleShot(1500, this, [this, encender]() {
        if (encender && m_falloBomba) {
            emit ordenFallida("Bomba", "La bomba no responde");
            return;
        }
        m_bomba = encender;
        emit actuadoresCambiados();
        emit ordenCumplida("Bomba");
    });
}

void SimuladorInvernadero::ordenValvula(int sector, bool abrir)
{
    if (sector < 1 || sector > 3) return;
    QTimer::singleShot(1500, this, [this, sector, abrir]() {
        m_valvula[sector - 1] = abrir;
        emit actuadoresCambiados();
        emit ordenCumplida("Válvula " + QString::number(sector));
    });
}

void SimuladorInvernadero::regarProgramado(int sector, int minutos)
{
    if (sector < 1 || sector > 3) return;
    m_riegoProgramado[sector - 1] = minutos * 60;
}

void SimuladorInvernadero::ponerConsignas(int tMin, int tMax, int mallas)
{
    m_tMin = tMin;
    m_tMax = tMax;
    m_radiacionMallas = mallas;
}

void SimuladorInvernadero::ordenCalefaccion(bool encender)
{
    QTimer::singleShot(1500, this, [this, encender]() {
        m_calefaccion = encender;
        emit actuadoresCambiados();
        emit ordenCumplida("Calefacción");
    });
}

void SimuladorInvernadero::ordenVentanas(int porcentaje)
{
    porcentaje = qBound(0, porcentaje, 100);
    QTimer::singleShot(1500, this, [this, porcentaje]() {
        m_ventanas = porcentaje;
        emit actuadoresCambiados();
        emit ordenCumplida("Ventanas");
    });
}

void SimuladorInvernadero::ordenMallas(int porcentaje)
{
    porcentaje = qBound(0, porcentaje, 100);
    QTimer::singleShot(1500, this, [this, porcentaje]() {
        m_mallas = porcentaje;
        emit actuadoresCambiados();
        emit ordenCumplida("Mallas");
    });
}

// ── Fallos provocados ───────────────────────────────────────────────────
void SimuladorInvernadero::provocarHelada(bool activo)
{
    if (m_falloHelada == activo) return;
    m_falloHelada = activo;
    emit fallosCambiados();
}

void SimuladorInvernadero::provocarFalloBomba(bool activo)
{
    if (m_falloBomba == activo) return;
    m_falloBomba = activo;
    if (activo && m_bomba) {        // la bomba averiada se para
        m_bomba = false;
        emit actuadoresCambiados();
    }
    emit fallosCambiados();
    emit datosCambiados();
}

void SimuladorInvernadero::provocarFalloSensor(bool activo)
{
    if (m_falloSensor == activo) return;
    m_falloSensor = activo;
    emit fallosCambiados();
    emit datosCambiados();
}

void SimuladorInvernadero::provocarCorteAgua(bool activo)
{
    if (m_falloAgua == activo) return;
    m_falloAgua = activo;
    emit fallosCambiados();
    emit datosCambiados();
}

// ── Cada segundo ────────────────────────────────────────────────────────
void SimuladorInvernadero::paso()
{
    // Ruido pequeño para que los valores no estén quietos
    const double ruido = (QRandomGenerator::global()->generateDouble() - 0.5) * 0.1;

    // Exterior: con helada baja hasta -8 °C (madrugada, sin sol)
    const double objetivoExterior = m_falloHelada ? -8 : 12;
    m_tempExterior += qBound(-0.4, objetivoExterior - m_tempExterior, 0.4) + ruido;
    m_radiacion = m_falloHelada ? 0 : 400 + ruido * 100;
    m_humedadExterior = m_falloHelada ? 90 : 75;

    // Interior: tiende a un valor que depende del exterior, el sol,
    // las ventanas, las mallas y la calefacción
    const double sol = m_radiacion / 100.0 * (1 - m_mallas / 200.0);   // las mallas quitan la mitad como mucho
    // Con helada fuerte la calefacción no basta: el interior baja de 5 °C aunque esté encendida
    double objetivoInterior = m_tempExterior + 4 + sol - m_ventanas / 25.0;
    if (m_calefaccion) objetivoInterior += 8;
    m_tempInterior += (objetivoInterior - m_tempInterior) * 0.08 + ruido;
    m_humedadInterior = qBound(30.0, 70 - (m_tempInterior - 15) * 1.5, 95.0);

    // Suelo: sube si se riega (bomba + válvula + agua) y baja poco a poco si no
    const bool riegoPosible = m_bomba && !m_falloBomba && !m_falloAgua;
    for (int i = 0; i < 3; i++) {
        if (riegoPosible && m_valvula[i]) m_suelo[i] = qMin(90.0, m_suelo[i] + 0.8);
        else m_suelo[i] = qMax(10.0, m_suelo[i] - 0.05);
    }
    for (int i = 0; i < 3; i++)
        if (m_riegoProgramado[i] > 0) m_riegoProgramado[i]--;

    if (!m_manual) controlAutomatico();
    emit datosCambiados();
}

// Control sencillo del modo automático (el «controlador» del invernadero)
void SimuladorInvernadero::controlAutomatico()
{
    bool cambia = false;

    // Clima. Sin dato de temperatura el controlador no lo toca (deja todo como estaba)
    if (!m_falloSensor) {
        // Calefacción por debajo de la mínima; ventanas a medias 4 °C antes de la máxima
        // y del todo al pasarla; mallas a partir de la radiación de la consigna
        const bool calefaccion = m_tempInterior < m_tMin;
        const int ventanas = m_tempInterior > m_tMax ? 100 : m_tempInterior > m_tMax - 4 ? 50 : 0;
        const int mallas = m_radiacion > m_radiacionMallas ? 50 : 0;
        if (calefaccion != m_calefaccion) { m_calefaccion = calefaccion; cambia = true; }
        if (ventanas != m_ventanas) { m_ventanas = ventanas; cambia = true; }
        if (mallas != m_mallas) { m_mallas = mallas; cambia = true; }
    }

    // Riego: abre por debajo del 45 % y cierra al llegar al 65 %,
    // y también mientras dura un riego programado
    bool algunaAbierta = false;
    for (int i = 0; i < 3; i++) {
        const bool abrir = m_riegoProgramado[i] > 0 || (m_valvula[i] ? m_suelo[i] < 65 : m_suelo[i] < 45);
        if (abrir != m_valvula[i]) { m_valvula[i] = abrir; cambia = true; }
        algunaAbierta = algunaAbierta || abrir;
    }
    const bool bomba = algunaAbierta && !m_falloBomba;
    if (bomba != m_bomba) { m_bomba = bomba; cambia = true; }

    if (cambia) emit actuadoresCambiados();
}