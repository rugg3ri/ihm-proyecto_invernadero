#include "supervisor.h"
#include <QLocale>
#include <QApplication>

// Umbral de la helada: lo pone Consignas (5 °C de partida, entrega 1).
// La alarma se resuelve al subir 1 °C por encima del umbral (para que no salte y se vaya sin parar).
static const double MARGEN_FIN_HELADA = 1.0;

// Número con coma decimal: 4,8
static QString numero(double valor)
{
    return QLocale(QLocale::Spanish).toString(valor, 'f', 1);
}

Supervisor::Supervisor(const QList<SimuladorInvernadero *> &sims, Historial *historial, QObject *parent)
    : QObject(parent), m_sims(sims), m_historial(historial)
{
    // Señales del simulador → lógica (CAMBIO SIMULADOR: nombres de las señales)
    for (int i = 0; i < m_sims.size(); i++) {
        SimuladorInvernadero *s = m_sims[i];
        connect(s, &SimuladorInvernadero::datosCambiados, this, [this, i]() { revisar(i); });
        connect(s, &SimuladorInvernadero::modoCambiado, this, [this, i]() { apuntarModo(i); });
        connect(s, &SimuladorInvernadero::ordenCumplida, this,
                [this, i](QString equipo) { apuntarOrden(i, equipo, true, ""); });
        connect(s, &SimuladorInvernadero::ordenFallida, this,
                [this, i](QString equipo, QString motivo) { apuntarOrden(i, equipo, false, motivo); });
    }
    connect(&m_reloj, &QTimer::timeout, this, &Supervisor::manualCambiado);
    m_reloj.start(30000);

    // Pitido de alarma (Tema 8: la señal sonora siempre acompaña a la visual).
    // Suena mientras haya una alarma activa sin silenciar: cada segundo si es la helada (crítica)
    // y cada 2 segundos si es otra. «Silenciar» lo para hasta que llega una alarma nueva.
    connect(&m_pitido, &QTimer::timeout, this, [this]() {
        if (estado() == 1 && !m_silenciada) {
            QApplication::beep();
            m_pitido.setInterval(critica() ? 1000 : 2000);
        }
    });
    m_pitido.start(1000);
}

// Lo llama Consignas al arrancar y al guardar
void Supervisor::ponerUmbralHelada(int inv, double umbral)
{
    if (inv >= 1 && inv <= 3) m_umbralHelada[inv - 1] = umbral;
}

// ── Detección de alarmas ────────────────────────────────────────────────
// CAMBIO SIMULADOR: aquí se leen las propiedades del simulador
void Supervisor::revisar(int i)
{
    SimuladorInvernadero *s = m_sims[i];
    const int inv = i + 1;

    // Helada: por debajo del umbral; se resuelve al subir 1 °C por encima (sin dato no se decide)
    if (s->sensorTempOk()) {
        const double umbral = m_umbralHelada[i];
        const bool yaHay = buscar(inv, "HELADA") >= 0;
        const bool hay = s->tempInterior() < (yaHay ? umbral + MARGEN_FIN_HELADA : umbral);
        comprobar(inv, "HELADA", hay, "interior " + numero(s->tempInterior()) + " °C (umbral " + QString::number(umbral) + " °C)");
    }
    comprobar(inv, "SENSOR SIN DATOS", !s->sensorTempOk(), "la temperatura interior no llega");
    comprobar(inv, "BOMBA AVERIADA", s->bombaEnFallo(), "la bomba de riego no arranca");
    comprobar(inv, "CORTE DE AGUA", !s->hayAgua(), "no hay presión en la red de riego");
}

// Crea, actualiza o resuelve una alarma según la condición «hay»
void Supervisor::comprobar(int inv, const QString &tipo, bool hay, const QString &detalle)
{
    const int k = buscar(inv, tipo);
    const QString hora = QTime::currentTime().toString("H:mm");

    if (hay && k < 0) {
        // Alarma nueva
        Alarma a;
        a.tipo = tipo;
        a.inv = inv;
        a.estado = 1;
        a.inicio = QDateTime::currentDateTime();
        a.detalle = detalle;
        QString nombre = tipo.left(1) + tipo.mid(1).toLower();      // «Helada»
        a.idHistorial = m_historial->anadir(inv, "Alarma", nombre + " · " + detalle, "Activa", "",
                                            "Empieza a las " + hora + ": " + detalle + ".");
        m_alarmas.append(a);
        m_silenciada = false;
        emit alarmasCambiadas();
    }
    else if (hay && k >= 0) {
        // Sigue: se actualiza el valor que se ve
        if (m_alarmas[k].detalle != detalle) {
            m_alarmas[k].detalle = detalle;
            emit alarmasCambiadas();
        }
    }
    else if (!hay && k >= 0) {
        if (m_alarmas[k].estado == 1) {
            // Se ha resuelto sola y nadie la ha reconocido: sigue en la barra
            m_alarmas[k].estado = 3;
            m_historial->cambiar(m_alarmas[k].idHistorial, "Resuelta sin reconocer", "",
                                 "Se resuelve a las " + hora + " sin que nadie la reconozca.");
            emit alarmasCambiadas();
        }
        else {
            cerrar(k, "Resuelta a las " + hora + ".");
        }
    }
}

// Quita la alarma de la lista y la deja como «Resuelta» en el historial
void Supervisor::cerrar(int k, const QString &comoAcaba)
{
    const Alarma a = m_alarmas.takeAt(k);
    m_historial->cambiar(a.idHistorial, "Resuelta", a.reconocidaPor, comoAcaba);
    m_ultima = a.tipo.left(1) + a.tipo.mid(1).toLower() + " · Inv. " + QString::number(a.inv)
               + " · " + a.inicio.toString("H:mm") + " · Resuelta";
    emit alarmasCambiadas();
}

int Supervisor::buscar(int inv, const QString &tipo) const
{
    for (int k = 0; k < m_alarmas.size(); k++)
        if (m_alarmas[k].inv == inv && m_alarmas[k].tipo == tipo && m_alarmas[k].estado != 3)
            return k;
    return -1;
}

// La que más importa: la activa más reciente; si no, una resuelta sin reconocer; si no, una reconocida
int Supervisor::principal() const
{
    for (int estado : {1, 3, 2})
        for (int k = m_alarmas.size() - 1; k >= 0; k--)
            if (m_alarmas[k].estado == estado) return k;
    return -1;
}

// ── Acciones del usuario ────────────────────────────────────────────────
void Supervisor::reconocer(const QString &usuario)
{
    const int k = principal();
    if (k < 0) return;
    const QString hora = QTime::currentTime().toString("H:mm");

    if (m_alarmas[k].estado == 1) {
        m_alarmas[k].estado = 2;
        m_alarmas[k].reconocidaPor = usuario;
        m_historial->cambiar(m_alarmas[k].idHistorial, "Reconocida", usuario,
                             "Reconocida por " + usuario + " a las " + hora + ".");
        emit alarmasCambiadas();
    }
    else if (m_alarmas[k].estado == 3) {
        m_alarmas[k].reconocidaPor = usuario;
        cerrar(k, "Reconocida por " + usuario + " a las " + hora + ", ya resuelta.");
    }
}

void Supervisor::silenciar()
{
    if (m_silenciada) return;
    m_silenciada = true;
    emit alarmasCambiadas();
}

// ── Eventos para el historial ───────────────────────────────────────────
void Supervisor::apuntarOrden(int i, const QString &equipo, bool cumplida, const QString &motivo)
{
    const QString quien = m_historial->usuario().isEmpty() ? "Alguien sin sesión" : m_historial->usuario();
    const QString hora = QTime::currentTime().toString("H:mm:ss");
    if (cumplida)
        m_historial->anadir(i + 1, "Accionamiento", equipo + ": " + estadoEquipo(i, equipo), "—",
                            m_historial->usuario(), quien + " envió la orden; el equipo la confirmó a las " + hora + ".");
    else
        m_historial->anadir(i + 1, "Accionamiento", equipo + ": sin respuesta", "—",
                            m_historial->usuario(), quien + " envió la orden y falló a las " + hora + ": " + motivo + ".");
}

void Supervisor::apuntarModo(int i)
{
    const bool manual = m_sims[i]->manual();
    const QString quien = m_historial->usuario().isEmpty() ? "Alguien sin sesión" : m_historial->usuario();
    m_inicioManual[i] = QDateTime::currentDateTime();
    m_historial->anadir(i + 1, "Cambio de modo", manual ? "Automático → Manual" : "Manual → Automático", "—",
                        m_historial->usuario(),
                        quien + " pasó el invernadero " + QString::number(i + 1) + (manual ? " a manual." : " a automático."));
    emit manualCambiado();
}

// Cómo ha quedado el equipo tras la orden · CAMBIO SIMULADOR
QString Supervisor::estadoEquipo(int i, const QString &equipo) const
{
    SimuladorInvernadero *s = m_sims[i];
    if (equipo == "Bomba")       return s->bomba() ? "Encendida" : "Apagada";
    if (equipo == "Calefacción") return s->calefaccion() ? "Encendida" : "Apagada";
    if (equipo == "Ventanas")    return QString::number(s->ventanas()) + " %";
    if (equipo == "Mallas")      return QString::number(s->mallas()) + " %";
    if (equipo == "Válvula 1")   return s->valvula1() ? "Abierta" : "Cerrada";
    if (equipo == "Válvula 2")   return s->valvula2() ? "Abierta" : "Cerrada";
    if (equipo == "Válvula 3")   return s->valvula3() ? "Abierta" : "Cerrada";
    return "";
}

// ── Lo que lee QML ──────────────────────────────────────────────────────
int Supervisor::estado() const
{
    const int k = principal();
    return k < 0 ? 0 : m_alarmas[k].estado;
}

QString Supervisor::titulo() const
{
    const int k = principal();
    return k < 0 ? "" : m_alarmas[k].tipo;
}

int Supervisor::invernadero() const
{
    const int k = principal();
    return k < 0 ? 0 : m_alarmas[k].inv;
}

QString Supervisor::detalle() const
{
    const int k = principal();
    return k < 0 ? "" : m_alarmas[k].detalle;
}

QString Supervisor::accion() const
{
    const QString t = titulo();
    if (t == "HELADA")           return "Cierra las ventanas y enciende la calefacción.";
    if (t == "BOMBA AVERIADA")   return "Avisa a mantenimiento. Hasta que se arregle no se riega.";
    if (t == "SENSOR SIN DATOS") return "Revisa el sensor. Sin él, el clima no se controla solo.";
    if (t == "CORTE DE AGUA")    return "Comprueba la llegada de agua. Los riegos no se hacen.";
    return "";
}

QString Supervisor::desde() const
{
    const int k = principal();
    return k < 0 ? "" : m_alarmas[k].inicio.toString("H:mm");
}

QString Supervisor::reconocidaPor() const
{
    const int k = principal();
    return k < 0 ? "" : m_alarmas[k].reconocidaPor;
}

bool Supervisor::critica() const
{
    return titulo() == "HELADA";
}

QStringList Supervisor::avisos() const
{
    QStringList lista = {"", "", ""};
    for (const Alarma &a : m_alarmas)
        if (a.estado != 3 && a.inv >= 1 && a.inv <= 3)
            lista[a.inv - 1] = a.tipo.left(1) + a.tipo.mid(1).toLower() + ": " + a.detalle;
    return lista;
}

QVariantList Supervisor::heladas() const
{
    QVariantList lista = {false, false, false};
    for (const Alarma &a : m_alarmas)
        if (a.tipo == "HELADA" && a.estado != 3 && a.inv >= 1 && a.inv <= 3)
            lista[a.inv - 1] = true;
    return lista;
}

QVariantList Supervisor::minutosManual() const
{
    QVariantList lista;
    for (int i = 0; i < 3; i++) {
        const bool manual = i < m_sims.size() && m_sims[i]->manual();
        lista.append(manual ? m_inicioManual[i].secsTo(QDateTime::currentDateTime()) / 60 : 0);
    }
    return lista;
}

QStringList Supervisor::tiemposManual() const
{
    QStringList lista;
    const QVariantList minutos = minutosManual();
    for (const QVariant &m : minutos) {
        const int min = m.toInt();
        lista.append(min < 60 ? QString::number(min) + " min"
                              : QString::number(min / 60) + " h " + QString::number(min % 60) + " min");
    }
    return lista;
}