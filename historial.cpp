#include "historial.h"
#include <QFile>
#include <QTextStream>

Historial::Historial(const QString &fichero, QObject *parent)
    : QAbstractListModel(parent), m_fichero(fichero)
{
    cargar();
}

// ── Modelo (S5) ─────────────────────────────────────────────────────────
int Historial::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid()) return 0;
    return m_registros.size();
}

QVariant Historial::data(const QModelIndex &index, int role) const
{
    if (!index.isValid()) return {};
    if (index.row() >= m_registros.size()) return {};
    const Registro &r = m_registros.at(index.row());

    switch (role) {
    case CuandoRole: {
        // «Hoy 9:12», «Ayer 8:00» o «02/12 10:20»
        const int dias = r.cuando.date().daysTo(QDate::currentDate());
        const QString hora = r.cuando.toString("H:mm");
        if (dias == 0) return "Hoy " + hora;
        if (dias == 1) return "Ayer " + hora;
        return r.cuando.toString("dd/MM ") + hora;
    }
    case InvRole:     return "Inv " + QString::number(r.inv);
    case TipoRole:    return r.tipo;
    case QueRole:     return r.que;
    case EstadoRole:  return r.estado;
    case QuienRole:   return r.quien;
    case DetalleRole: return r.detalle;
    default:          return {};
    }
}

QHash<int, QByteArray> Historial::roleNames() const
{
    return {
             { CuandoRole,  "cuando" },
             { InvRole,     "inv" },
             { TipoRole,    "tipo" },
             { QueRole,     "que" },
             { EstadoRole,  "estado" },
             { QuienRole,   "quien" },
             { DetalleRole, "detalle" },
             };
}

void Historial::setUsuario(const QString &usuario)
{
    if (m_usuario == usuario) return;
    m_usuario = usuario;
    emit usuarioChanged();
}

// ── Añadir y cambiar filas ──────────────────────────────────────────────
int Historial::anadir(int inv, const QString &tipo, const QString &que, const QString &estado,
                      const QString &quien, const QString &detalle)
{
    Registro r;
    r.id = m_siguienteId++;
    r.cuando = QDateTime::currentDateTime();
    r.inv = inv;
    r.tipo = tipo;
    r.que = que;
    r.estado = estado;
    r.quien = quien.isEmpty() ? "—" : quien;
    r.detalle = detalle;

    // la fila nueva va arriba (fila 0)
    beginInsertRows(QModelIndex(), 0, 0);
    m_registros.prepend(r);
    endInsertRows();

    guardar();
    return r.id;
}

void Historial::cambiar(int id, const QString &estado, const QString &quien, const QString &masDetalle)
{
    for (int i = 0; i < m_registros.size(); i++) {
        if (m_registros[i].id != id) continue;
        m_registros[i].estado = estado;
        if (!quien.isEmpty()) m_registros[i].quien = quien;
        m_registros[i].detalle += " " + masDetalle;
        emit dataChanged(index(i), index(i));    // la vista vuelve a pintar esa fila
        guardar();
        return;
    }
}

void Historial::registrarEvento(int inv, const QString &tipo, const QString &que, const QString &detalle)
{
    anadir(inv, tipo, que, "—", m_usuario, detalle);
}

// ── Fichero ─────────────────────────────────────────────────────────────
// Una línea por fila, campos separados por «;» (se abre también con Excel):
// id;fecha;invernadero;tipo;qué;estado;quién;detalle
void Historial::guardar() const
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text)) return;
    QTextStream out(&f);
    out.setGenerateByteOrderMark(true);          // para que Excel lea bien las tildes
    out << "id;fecha;invernadero;tipo;que;estado;quien;detalle\n";
    for (const Registro &r : m_registros) {
        QStringList campos = { QString::number(r.id), r.cuando.toString(Qt::ISODate), QString::number(r.inv),
                              r.tipo, r.que, r.estado, r.quien, r.detalle };
        for (QString &c : campos) c.replace(";", ",").replace("\n", " ");   // no romper el formato
        out << campos.join(";") << "\n";
    }
}

void Historial::cargar()
{
    QFile f(m_fichero);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;   // la primera vez no existe
    QTextStream in(&f);
    in.readLine();                                 // cabecera
    while (!in.atEnd()) {
        const QStringList c = in.readLine().split(";");
        if (c.size() < 8) continue;
        Registro r;
        r.id = c[0].toInt();
        r.cuando = QDateTime::fromString(c[1], Qt::ISODate);
        r.inv = c[2].toInt();
        r.tipo = c[3];
        r.que = c[4];
        r.estado = c[5];
        r.quien = c[6];
        r.detalle = c[7];
        // Una alarma que seguía abierta cuando se cerró la aplicación
        if (r.estado == "Activa" || r.estado == "Reconocida") {
            r.estado = "Sin cerrar";
            r.detalle += " La aplicación se cerró con la alarma abierta.";
        }
        m_registros.append(r);
        m_siguienteId = qMax(m_siguienteId, r.id + 1);
    }
}

// ── Filtro (S6) ─────────────────────────────────────────────────────────
void FiltroHistorial::setTipo(const QString &tipo)
{
    if (m_tipo == tipo) return;
    m_tipo = tipo;
    invalidate();                 // vuelve a pasar el filtro
    emit filtroChanged();
}

void FiltroHistorial::setInv(int inv)
{
    if (m_inv == inv) return;
    m_inv = inv;
    invalidate();
    emit filtroChanged();
}

void FiltroHistorial::setDias(int dias)
{
    if (m_dias == dias) return;
    m_dias = dias;
    invalidate();
    emit filtroChanged();
}

bool FiltroHistorial::filterAcceptsRow(int fila, const QModelIndex &padre) const
{
    const QModelIndex i = sourceModel()->index(fila, 0, padre);
    const QString tipo = i.data(Historial::TipoRole).toString();
    const QString inv = i.data(Historial::InvRole).toString();
    const Historial *h = static_cast<Historial *>(sourceModel());
    const int antiguedad = h->fecha(fila).date().daysTo(QDate::currentDate());

    if (m_tipo != "Todos" && tipo != m_tipo) return false;
    if (m_inv != 0 && inv != "Inv " + QString::number(m_inv)) return false;
    if (antiguedad >= m_dias) return false;
    return true;
}
