#include "programacion.h"
#include "simulador_invernadero.h"
#include "historial.h"
#include <QFile>
#include <QTextStream>
#include <QDateTime>

// para ordenar los bloques de un día por hora
static bool antes(const Programa &a, const Programa &b) { return a.hora < b.hora; }

static const QStringList DIAS = { "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo" };

Programacion::Programacion(QList<SimuladorInvernadero*> sims, Historial *historial,
                           const QString &fichero, QObject *parent)
    : QObject(parent), m_sims(sims), m_historial(historial), m_fichero(fichero)
{
    cargar();
    if (m_programas.isEmpty()) porDefecto();

    // El reloj salta justo al empezar cada minuto (no se pregunta cada segundo)
    m_reloj.setSingleShot(true);
    connect(&m_reloj, &QTimer::timeout, this, &Programacion::comprobarHora);
    ponerEnHora();
}

// ── Lo que ve QML ───────────────────────────────────────────────────────
QVariantList Programacion::calendario() const
{
    QVariantList invs;
    for (int inv = 1; inv <= 3; inv++) {
        QVariantList sectores;
        for (int sector = 1; sector <= 3; sector++) {
            QVariantList dias;
            for (int dia = 0; dia < 7; dia++) {
                // los bloques de ese día, ordenados por hora
                QList<Programa> deEseDia;
                for (const Programa &p : m_programas)
                    if (p.inv == inv && p.sector == sector && p.dia == dia) deEseDia.append(p);
                std::sort(deEseDia.begin(), deEseDia.end(), antes);
                QVariantList bloques;
                for (const Programa &p : deEseDia)
                    bloques.append(QVariantMap{ { "id", p.id }, { "tipo", p.tipo },
                                                { "hora", p.hora.toString("H:mm") },
                                                { "minutos", p.minutos }, { "texto", texto(p) } });
                dias.append(QVariant(bloques));
            }
            sectores.append(QVariant(dias));
        }
        invs.append(QVariant(sectores));
    }
    return invs;
}

QVariantMap Programacion::bloque(int id) const
{
    const int i = buscar(id);
    if (i < 0) return { { "id", -1 } };
    const Programa &p = m_programas.at(i);
    return { { "id", p.id }, { "tipo", p.tipo }, { "sector", p.sector }, { "dia", p.dia },
             { "hora", p.hora.hour() }, { "minuto", p.hora.minute() }, { "minutos", p.minutos },
             { "texto", texto(p) } };
}

QVariantMap Programacion::primero(int inv, int sector) const
{
    int mejor = -1;
    for (int i = 0; i < m_programas.size(); i++) {
        const Programa &p = m_programas.at(i);
        if (p.inv != inv || p.sector != sector || p.tipo != "Riego") continue;
        if (mejor < 0 || p.dia < m_programas.at(mejor).dia
            || (p.dia == m_programas.at(mejor).dia && p.hora < m_programas.at(mejor).hora)) mejor = i;
    }
    return mejor < 0 ? QVariantMap{ { "id", -1 } } : bloque(m_programas.at(mejor).id);
}

// "Riego · S1 · Lunes · 7:30 · 25 min"
QString Programacion::texto(const Programa &p) const
{
    return p.tipo + " · S" + QString::number(p.sector) + " · " + DIAS.at(p.dia) + " · "
         + p.hora.toString("H:mm") + " · " + QString::number(p.minutos) + " min";
}

// ── Cambios ─────────────────────────────────────────────────────────────
int Programacion::anadir(int inv, const QString &tipo, int sector, int hora, int minuto,
                         int minutos, const QVariantList &dias)
{
    if (!solape(inv, sector, hora, minuto, minutos, dias, -1).isEmpty()) return 0;
    int creados = 0;
    QStringList nombres;
    for (int dia = 0; dia < 7 && dia < dias.size(); dia++) {
        if (!dias.at(dia).toBool()) continue;
        m_programas.append({ m_siguienteId++, inv, sector, dia, QTime(hora, minuto), minutos, tipo });
        nombres.append(DIAS.at(dia));
        creados++;
    }
    if (creados == 0) return 0;
    guardar();
    emit cambiado();
    m_historial->registrarEvento(inv, "Programación",
        "Nuevo " + tipo.toLower() + " · S" + QString::number(sector),
        QTime(hora, minuto).toString("H:mm") + " · " + QString::number(minutos) + " min · " + nombres.join(", "));
    return creados;
}

void Programacion::cambiar(int id, const QString &tipo, int sector, int hora, int minuto, int minutos)
{
    const int i = buscar(id);
    if (i < 0) return;
    Programa &p = m_programas[i];
    QVariantList soloEseDia = { false, false, false, false, false, false, false };
    soloEseDia[p.dia] = true;
    if (!solape(p.inv, sector, hora, minuto, minutos, soloEseDia, id).isEmpty()) return;

    const QString antes = texto(p);
    p.tipo = tipo;
    p.sector = sector;
    p.hora = QTime(hora, minuto);
    p.minutos = minutos;
    guardar();
    emit cambiado();
    m_historial->registrarEvento(p.inv, "Programación", "Cambio de " + tipo.toLower() + " · S" + QString::number(sector),
                                 "Antes: " + antes + " · Ahora: " + texto(p));
}

void Programacion::borrar(int id)
{
    const int i = buscar(id);
    if (i < 0) return;
    const Programa p = m_programas.takeAt(i);
    guardar();
    emit cambiado();
    m_historial->registrarEvento(p.inv, "Programación", "Borrado " + p.tipo.toLower() + " · S" + QString::number(p.sector),
                                 texto(p));
}

// Dos programas del mismo sector se solapan si coinciden en el tiempo el mismo día
// (riego y abonado van por el mismo goteo: no pueden ir a la vez)
QString Programacion::solape(int inv, int sector, int hora, int minuto, int minutos,
                             const QVariantList &dias, int ignorar) const
{
    const int inicio = hora * 60 + minuto;
    const int fin = inicio + minutos;
    for (const Programa &p : m_programas) {
        if (p.id == ignorar || p.inv != inv || p.sector != sector) continue;
        if (p.dia >= dias.size() || !dias.at(p.dia).toBool()) continue;
        const int otroInicio = p.hora.hour() * 60 + p.hora.minute();
        const int otroFin = otroInicio + p.minutos;
        if (inicio < otroFin && otroInicio < fin) return texto(p);
    }
    return "";
}

int Programacion::buscar(int id) const
{
    for (int i = 0; i < m_programas.size(); i++)
        if (m_programas.at(i).id == id) return i;
    return -1;
}

// ── Aplicar el programa ─────────────────────────────────────────────────
void Programacion::ponerEnHora()
{
    const QTime ahora = QTime::currentTime();
    m_reloj.start(60000 - (ahora.second() * 1000 + ahora.msec()) + 50);   // hasta el próximo minuto
}

void Programacion::comprobarHora()
{
    const QDateTime ahora = QDateTime::currentDateTime();
    const int dia = ahora.date().dayOfWeek() - 1;                // Qt: 1 = lunes
    const QTime minuto(ahora.time().hour(), ahora.time().minute());
    for (const Programa &p : m_programas) {
        if (p.dia != dia || p.hora != minuto) continue;
        SimuladorInvernadero *sim = m_sims.at(p.inv - 1);
        const QString que = p.tipo + " programado · S" + QString::number(p.sector);
        if (sim->manual()) {
            // En manual la programación no se aplica (se avisa en la barra de modo)
            m_historial->anadir(p.inv, "Programación", que + " no aplicado", "—", "Sistema",
                                texto(p) + " · El invernadero estaba en manual.");
            continue;
        }
        sim->regarProgramado(p.sector, p.minutos);               // CAMBIO SIMULADOR
        m_historial->anadir(p.inv, "Programación", que, "—", "Sistema", texto(p));
    }
    ponerEnHora();
}

// ── Fichero ─────────────────────────────────────────────────────────────
// id;invernadero;sector;dia;hora;minutos;tipo   (dia: 0 = lunes)
void Programacion::guardar() const
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text)) return;
    QTextStream out(&f);
    out << "id;invernadero;sector;dia;hora;minutos;tipo\n";
    for (const Programa &p : m_programas)
        out << p.id << ";" << p.inv << ";" << p.sector << ";" << p.dia << ";"
            << p.hora.toString("HH:mm") << ";" << p.minutos << ";" << p.tipo << "\n";
}

void Programacion::cargar()
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;   // la primera vez no existe
    QTextStream in(&f);
    in.readLine();                                                 // cabecera
    while (!in.atEnd()) {
        const QStringList c = in.readLine().split(";");
        if (c.size() < 7) continue;
        Programa p { c[0].toInt(), c[1].toInt(), c[2].toInt(), c[3].toInt(),
                     QTime::fromString(c[4], "HH:mm"), c[5].toInt(), c[6] };
        if (p.inv < 1 || p.inv > 3 || p.sector < 1 || p.sector > 3 || p.dia < 0 || p.dia > 6 || !p.hora.isValid()) continue;
        m_programas.append(p);
        m_siguienteId = qMax(m_siguienteId, p.id + 1);
    }
}

// La primera vez: el programa de los bocetos, igual en los 3 invernaderos
void Programacion::porDefecto()
{
    for (int inv = 1; inv <= 3; inv++) {
        m_programas.append({ m_siguienteId++, inv, 1, 0, QTime(7, 30), 25, "Riego" });
        m_programas.append({ m_siguienteId++, inv, 1, 2, QTime(8, 0), 15, "Abonado" });
        m_programas.append({ m_siguienteId++, inv, 2, 0, QTime(9, 30), 30, "Riego" });
        m_programas.append({ m_siguienteId++, inv, 2, 2, QTime(8, 0), 30, "Riego" });
        m_programas.append({ m_siguienteId++, inv, 2, 4, QTime(9, 0), 15, "Abonado" });
        m_programas.append({ m_siguienteId++, inv, 3, 0, QTime(11, 0), 20, "Riego" });
        m_programas.append({ m_siguienteId++, inv, 3, 3, QTime(10, 30), 20, "Abonado" });
    }
    guardar();
}
