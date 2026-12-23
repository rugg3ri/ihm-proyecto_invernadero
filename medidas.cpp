#include "medidas.h"
#include <QFile>
#include <QTextStream>
#include <QtMath>

static const int SEGUNDOS_ENTRE_MEDIDAS = 10;
static const int DIAS_GUARDADOS = 7;
static const int MAX_PUNTOS = 600;      // puntos como mucho por línea (más no se ven y va más lento)
static const int HUECO_SEGUNDOS = 60;   // sin medidas más de 1 min = aplicación cerrada: la línea se corta

Medidas::Medidas(const QList<SimuladorInvernadero *> &sims, Historial *historial,
                 const QString &fichero, QObject *parent)
    : QObject(parent), m_sims(sims), m_historial(historial), m_fichero(fichero)
{
    cargar();
    ponerUltimos(10);
    medir();                                         // primera medida al arrancar
    connect(&m_timer, &QTimer::timeout, this, &Medidas::medir);
    m_timer.start(SEGUNDOS_ENTRE_MEDIDAS * 1000);
}

QStringList Medidas::variables() const
{
    return { "Temperatura interior (°C)", "Temperatura exterior (°C)", "Humedad del aire (%)",
             "Radiación (W/m²)", "Humedad del suelo (%)" };
}

// ── Medir ───────────────────────────────────────────────────────────────

void Medidas::medir()
{
    for (int i = 0; i < m_sims.size(); i++) {
        SimuladorInvernadero *s = m_sims[i];
        Muestra m;
        m.cuando = QDateTime::currentDateTime();
        m.inv = i + 1;
        // Sensor sin datos: no se apunta la temperatura (queda un hueco, no un valor falso)
        m.valores[TempInterior] = s->sensorTempOk() ? s->tempInterior() : qQNaN();
        m.valores[TempExterior] = s->tempExterior();
        m.valores[HumedadAire]  = s->humedadInterior();
        m.valores[Radiacion]    = s->radiacion();
        m.valores[Suelo1]       = s->humedadSuelo1();
        m.valores[Suelo2]       = s->humedadSuelo2();
        m.valores[Suelo3]       = s->humedadSuelo3();
        m_muestras.append(m);
        guardar(m);
    }
    // Rango en vivo: el final de la gráfica es «ahora»
    if (m_minutos > 0) ponerUltimos(m_minutos);
    emit nuevaMedida();
}

// ── Rango ───────────────────────────────────────────────────────────────

void Medidas::ponerUltimos(int minutos)
{
    m_minutos = minutos;
    m_hasta = QDateTime::currentDateTime();
    m_desde = m_hasta.addSecs(-60 * minutos);
    emit rangoCambiado();
}

// 0 = hoy, 1 = ayer… (como la lista «dias»)
void Medidas::ponerDias(int desdeDia, int hastaDia)
{
    if (desdeDia < hastaDia) qSwap(desdeDia, hastaDia);       // por si los eligen al revés
    const QDate hoy = QDate::currentDate();
    m_minutos = 0;
    m_desde = QDateTime(hoy.addDays(-desdeDia), QTime(0, 0));
    m_hasta = QDateTime(hoy.addDays(-hastaDia), QTime(23, 59, 59));
    emit rangoCambiado();
}

QString Medidas::formatoHora() const
{
    // Hasta 2 días se ve la hora; más, el día
    return m_desde.secsTo(m_hasta) <= 2 * 24 * 3600 ? "H:mm" : "dd/MM";
}

int Medidas::marcasTiempo() const
{
    // Divisiones del eje de tiempo: cada minuto (10 min), cada 10 min (1 hora),
    // cada 3 h (24 h) o cada día (7 días y a medida)
    if (m_minutos == 0) return m_desde.daysTo(m_hasta) + 1;
    if (m_minutos <= 10) return m_minutos;
    if (m_minutos <= 60) return 6;
    if (m_minutos <= 24 * 60) return 8;
    return m_minutos / (24 * 60);
}

QString Medidas::textoRango() const
{
    if (m_minutos == 0)
        return m_desde.toString("dd/MM") + " – " + m_hasta.toString("dd/MM");
    if (m_minutos < 60)
        return "últimos " + QString::number(m_minutos) + " min";
    if (m_minutos < 24 * 60)
        return "última hora";
    if (m_minutos == 24 * 60)
        return "últimas 24 horas";
    return "últimos " + QString::number(m_minutos / (24 * 60)) + " días";
}

QStringList Medidas::dias() const
{
    QStringList lista = { "Hoy", "Ayer" };
    for (int d = 2; d < DIAS_GUARDADOS; d++)
        lista << QDate::currentDate().addDays(-d).toString("dd/MM");
    return lista;
}

// ── Para la gráfica ─────────────────────────────────────────────────────

void Medidas::rellenar(QXYSeries *serie, int inv, int variable, int sector) const
{
    if (!serie) return;
    // «Humedad del suelo» es la última de la lista: se elige el sector
    const int col = columna(variable, sector);

    // Medidas de ese invernadero dentro del rango.
    // Un punto NaN corta la línea: así se ve un hueco cuando el sensor no da datos
    // o cuando la aplicación estuvo cerrada (en vez de una recta que no es verdad).
    QList<QPointF> puntos;
    QDateTime anterior;
    for (const Muestra &m : m_muestras) {
        if (m.inv != inv || m.cuando < m_desde || m.cuando > m_hasta) continue;
        const double x = m.cuando.toMSecsSinceEpoch();
        if (anterior.isValid() && anterior.secsTo(m.cuando) > HUECO_SEGUNDOS)
            puntos.append(QPointF(x - 1, qQNaN()));
        puntos.append(QPointF(x, m.valores[col]));
        anterior = m.cuando;
    }
    // Si hay demasiados (7 días = 60 000 medidas), se coge una de cada N (los huecos se dejan)
    if (puntos.size() > MAX_PUNTOS) {
        const int paso = puntos.size() / MAX_PUNTOS + 1;
        QList<QPointF> menos;
        for (int i = 0; i < puntos.size(); i++)
            if (i % paso == 0 || qIsNaN(puntos[i].y())) menos.append(puntos[i]);
        menos.append(puntos.last());
        puntos = menos;
    }
    serie->replace(puntos);
}

void Medidas::umbral(QXYSeries *serie, double valor) const
{
    if (!serie) return;
    serie->replace({ QPointF(m_desde.toMSecsSinceEpoch(), valor), QPointF(m_hasta.toMSecsSinceEpoch(), valor) });
}

QVariantList Medidas::alarmas(int inv, double anchoEtiqueta) const
{
    QVariantList lista;
    for (int fila = 0; fila < m_historial->rowCount(); fila++) {
        const QModelIndex i = m_historial->index(fila);
        const QDateTime cuando = m_historial->fecha(fila);
        if (i.data(Historial::TipoRole).toString() != "Alarma") continue;
        const int deInv = i.data(Historial::InvRole).toString().remove("Inv ").toInt();
        if (inv != 0 && deInv != inv) continue;
        if (cuando < m_desde || cuando > m_hasta) continue;
        QVariantMap a;
        a["pos"] = posicion(cuando);
        a["inv"] = deInv;
        a["titulo"] = i.data(Historial::QueRole).toString().section(" · ", 0, 0);   // HELADA, BOMBA AVERIADA…
        a["que"] = i.data(Historial::QueRole);
        a["cuando"] = i.data(Historial::CuandoRole);
        a["estado"] = i.data(Historial::EstadoRole);
        a["quien"] = i.data(Historial::QuienRole);
        a["detalle"] = i.data(Historial::DetalleRole);
        lista.prepend(a);           // el historial va del más nuevo al más viejo: así quedan por hora
    }

    // Filas de las etiquetas: cada alarma va a la primera fila (de 3) donde no pisa a otra.
    // Si no cabe en ninguna, su etiqueta es solo «⚠» (la ficha sale igual al pasar el ratón).
    const int FILAS = 3;
    const double anchoIcono = 36.0 / 360 * anchoEtiqueta;    // la etiqueta «⚠» sola es mucho más estrecha
    double libreDesde[FILAS] = { -1, -1, -1 };     // dónde acaba la última etiqueta de cada fila
    for (int i = 0; i < lista.size(); i++) {
        QVariantMap a = lista[i].toMap();
        const double pos = a["pos"].toDouble();
        int fila = -1;
        bool completa = true;
        // primero con el texto entero y, si no cabe, solo con «⚠»
        for (int intento = 0; intento < 2 && fila < 0; intento++) {
            completa = intento == 0;
            const double ancho = completa ? anchoEtiqueta : anchoIcono;
            const bool izquierda = pos + ancho > 1;       // no cabe a la derecha: va a la izquierda de la línea
            const double empieza = izquierda ? pos - ancho : pos;
            for (int f = 0; f < FILAS && fila < 0; f++)
                if (empieza > libreDesde[f]) fila = f;
            if (fila >= 0) {
                libreDesde[fila] = empieza + ancho;
                a["izquierda"] = izquierda;
            }
        }
        if (fila < 0) { fila = FILAS - 1; a["izquierda"] = false; }   // ni así: se monta (muy raro)
        a["fila"] = fila;
        a["completa"] = completa;
        lista[i] = a;
    }
    return lista;
}

double Medidas::posicion(const QDateTime &cuando) const
{
    return qBound(0.0, double(m_desde.msecsTo(cuando)) / m_desde.msecsTo(m_hasta), 1.0);
}

// Un tramo sin datos (franja gris de la gráfica)
QVariantMap Medidas::tramo(const QDateTime &de, const QDateTime &a, int fila, const QString &texto) const
{
    QVariantMap h;
    h["desde"] = posicion(de);
    h["hasta"] = posicion(a);
    h["fila"] = fila;
    h["texto"] = texto;
    return h;
}

QVariantList Medidas::huecos(int inv, int variable1, int variable2, int sector) const
{
    QVariantList lista;
    const QList<int> invernaderos = inv == 0 ? QList<int>{ 1, 2, 3 } : QList<int>{ inv };
    for (int n : invernaderos) {
        QDateTime anterior;          // última medida de este invernadero
        QDateTime sinDatosDesde;     // inicio del tramo con el sensor sin datos
        for (const Muestra &m : m_muestras) {
            if (m.inv != n || m.cuando < m_desde || m.cuando > m_hasta) continue;
            // Aplicación cerrada: lo mismo en los tres invernaderos, se apunta una vez (con el primero).
            // También al principio del rango si la primera medida llega tarde.
            const QDateTime inicio = anterior.isValid() ? anterior : m_desde;
            if (n == invernaderos.first() && inicio.secsTo(m.cuando) > HUECO_SEGUNDOS)
                lista.append(tramo(inicio, m.cuando, 0, "Sin registro (aplicación cerrada)"));
            // Sensor sin datos en alguna de las variables que se ven
            const bool falta = qIsNaN(m.valores[columna(variable1, sector)])
                            || (variable2 >= 0 && qIsNaN(m.valores[columna(variable2, sector)]));
            if (falta && !sinDatosDesde.isValid()) sinDatosDesde = m.cuando;
            if (!falta && sinDatosDesde.isValid()) {
                lista.append(tramo(sinDatosDesde, m.cuando, n, "Inv. " + QString::number(n) + " sin datos"));
                sinDatosDesde = QDateTime();
            }
            anterior = m.cuando;
        }
        if (sinDatosDesde.isValid())                 // sigue sin datos ahora mismo
            lista.append(tramo(sinDatosDesde, m_hasta, n, "Inv. " + QString::number(n) + " sin datos"));
    }
    return lista;
}

// ── Fichero ─────────────────────────────────────────────────────────────
// medidas.csv · una línea por medida:
// fecha;invernadero;t_interior;t_exterior;h_aire;radiacion;suelo1;suelo2;suelo3

void Medidas::guardar(const Muestra &m) const
{
    QFile f(m_fichero);
    const bool nuevo = !f.exists();
    if (!f.open(QIODevice::Append | QIODevice::Text)) return;
    QTextStream out(&f);
    if (nuevo) out << "fecha;invernadero;t_interior;t_exterior;h_aire;radiacion;suelo1;suelo2;suelo3\n";
    out << m.cuando.toString(Qt::ISODate) << ";" << m.inv;
    for (double v : m.valores)
        out << ";" << (qIsNaN(v) ? QString() : QString::number(v, 'f', 1));   // vacío = sin datos
    out << "\n";
}

void Medidas::cargar()
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;   // la primera vez no existe
    const QDateTime limite = QDateTime::currentDateTime().addDays(-DIAS_GUARDADOS);
    QTextStream in(&f);
    const QString cabecera = in.readLine();
    QStringList recientes;                          // líneas que se quedan en el fichero
    while (!in.atEnd()) {
        const QString linea = in.readLine();
        const QStringList c = linea.split(";");
        if (c.size() < 9) continue;
        Muestra m;
        m.cuando = QDateTime::fromString(c[0], Qt::ISODate);
        if (m.cuando < limite) continue;            // lo de hace más de 7 días se borra
        m.inv = c[1].toInt();
        for (int v = 0; v < 7; v++)
            m.valores[v] = c[2 + v].isEmpty() ? qQNaN() : c[2 + v].toDouble();
        m_muestras.append(m);
        recientes << linea;
    }
    f.close();

    // Se reescribe el fichero sin lo antiguo para que no crezca sin fin
    if (f.open(QIODevice::WriteOnly | QIODevice::Text)) {
        QTextStream out(&f);
        out << cabecera << "\n";
        for (const QString &l : recientes) out << l << "\n";
    }
}
