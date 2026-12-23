#include "consignas.h"
#include "simulador_invernadero.h"
#include "supervisor.h"
#include "historial.h"
#include <QFile>
#include <QTextStream>

Consignas::Consignas(QList<SimuladorInvernadero*> sims, Supervisor *supervisor, Historial *historial,
                     const QString &fichero, QObject *parent)
    : QObject(parent), m_sims(sims), m_supervisor(supervisor), m_historial(historial), m_fichero(fichero)
{
    cargar();                                   // si no hay fichero, se quedan los valores de partida
    for (int i = 0; i < 3; i++) aplicar(i);
}

QVariantList Consignas::valores() const
{
    QVariantList lista;
    for (const Consigna &c : m_consignas)
        lista.append(QVariantMap{ { "tMin", c.tMin }, { "tMax", c.tMax }, { "humedad", c.humedad },
                                  { "mallas", c.mallas }, { "helada", c.helada },
                                  { "ultimaFecha", c.cuando.isValid() ? c.cuando.toString("dd/MM · H:mm") + " · " + c.quien : "Sin cambios" },
                                  { "ultimoCambio", c.cambio.isEmpty() ? "Valores de partida" : c.cambio } });
    return lista;
}

bool Consignas::guardar(int inv, int tMin, int tMax, int humedad, int mallas, int helada)
{
    if (inv < 1 || inv > 3 || tMin >= tMax || helada >= tMin) return false;
    Consigna &c = m_consignas[inv - 1];

    // «anterior → nuevo» de lo que cambia (para el historial y «Último cambio»)
    QStringList cambios;
    if (c.tMin != tMin)       cambios << "Temperatura mínima: " + QString::number(c.tMin) + " → " + QString::number(tMin) + " °C";
    if (c.tMax != tMax)       cambios << "Temperatura máxima: " + QString::number(c.tMax) + " → " + QString::number(tMax) + " °C";
    if (c.humedad != humedad) cambios << "Humedad objetivo: " + QString::number(c.humedad) + " → " + QString::number(humedad) + " %";
    if (c.mallas != mallas)   cambios << "Mallas: " + QString::number(c.mallas) + " → " + QString::number(mallas) + " W/m²";
    if (c.helada != helada)   cambios << "Umbral de helada: " + QString::number(c.helada) + " → " + QString::number(helada) + " °C";
    if (cambios.isEmpty()) return true;

    c.tMin = tMin; c.tMax = tMax; c.humedad = humedad; c.mallas = mallas; c.helada = helada;
    c.cuando = QDateTime::currentDateTime();
    c.quien = m_historial->usuario();
    c.cambio = cambios.join("\n");
    aplicar(inv - 1);
    escribir();
    emit cambiado();
    m_historial->registrarEvento(inv, "Consigna", cambios.size() == 1 ? cambios.first().section(":", 0, 0) : "Consignas de clima",
                                 cambios.join(" · "));
    return true;
}

void Consignas::aplicar(int i)
{
    const Consigna &c = m_consignas[i];
    m_sims.at(i)->ponerConsignas(c.tMin, c.tMax, c.mallas);       // CAMBIO SIMULADOR
    m_supervisor->ponerUmbralHelada(i + 1, c.helada);
}

// ── Fichero ─────────────────────────────────────────────────────────────
// invernadero;tMin;tMax;humedad;mallas;helada;fecha;quien;cambio
void Consignas::escribir() const
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text)) return;
    QTextStream out(&f);
    out.setGenerateByteOrderMark(true);          // para que Excel lea bien las tildes
    out << "invernadero;tMin;tMax;humedad;mallas;helada;fecha;quien;cambio\n";
    for (int i = 0; i < 3; i++) {
        const Consigna &c = m_consignas[i];
        QString cambio = c.cambio;
        cambio.replace("\n", " | ").replace(";", ",");
        out << i + 1 << ";" << c.tMin << ";" << c.tMax << ";" << c.humedad << ";" << c.mallas << ";" << c.helada << ";"
            << c.cuando.toString(Qt::ISODate) << ";" << c.quien << ";" << cambio << "\n";
    }
}

void Consignas::cargar()
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;   // la primera vez no existe
    QTextStream in(&f);
    in.readLine();                                                 // cabecera
    while (!in.atEnd()) {
        const QStringList c = in.readLine().split(";");
        if (c.size() < 9) continue;
        const int inv = c[0].toInt();
        if (inv < 1 || inv > 3) continue;
        Consigna &k = m_consignas[inv - 1];
        k.tMin = c[1].toInt(); k.tMax = c[2].toInt(); k.humedad = c[3].toInt();
        k.mallas = c[4].toInt(); k.helada = c[5].toInt();
        k.cuando = QDateTime::fromString(c[6], Qt::ISODate);
        k.quien = c[7];
        k.cambio = QString(c[8]).replace(" | ", "\n");
    }
}
