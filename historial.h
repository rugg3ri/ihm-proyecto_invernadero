// Historial de alarmas y eventos (RF-02, RF-03).
// Modelo de lista para QML (S5: QAbstractListModel) que se guarda en un fichero
// de texto (historial.csv, junto al ejecutable). Se carga al arrancar.
#ifndef HISTORIAL_H
#define HISTORIAL_H

#include <QAbstractListModel>
#include <QSortFilterProxyModel>
#include <QDateTime>

// Una fila del historial
struct Registro {
    int id;
    QDateTime cuando;
    int inv;            // 1, 2 o 3
    QString tipo;       // Alarma, Cambio de modo, Accionamiento, Programación, Consigna
    QString que;        // qué pasó, en pocas palabras
    QString estado;     // Activa, Reconocida, Resuelta, Resuelta sin reconocer · "—" si no es alarma
    QString quien;
    QString detalle;
};

class Historial : public QAbstractListModel
{
    Q_OBJECT
    // Usuario con sesión (lo pone Estado.qml): se apunta como «quién» en los eventos
    Q_PROPERTY(QString usuario READ usuario WRITE setUsuario NOTIFY usuarioChanged)

public:
    enum HistorialRoles {
        CuandoRole = Qt::UserRole + 1,
        InvRole,
        TipoRole,
        QueRole,
        EstadoRole,
        QuienRole,
        DetalleRole
    };

    explicit Historial(const QString &fichero, QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString usuario() const { return m_usuario; }
    void setUsuario(const QString &usuario);

    // Añade una fila arriba y devuelve su id (para cambiar su estado después)
    int anadir(int inv, const QString &tipo, const QString &que, const QString &estado,
               const QString &quien, const QString &detalle);
    // Cambia el estado de una alarma ya apuntada y añade una frase a su detalle
    void cambiar(int id, const QString &estado, const QString &quien, const QString &masDetalle);

    // Desde QML: apuntar algo que ha hecho el usuario (programación, consignas…)
    Q_INVOKABLE void registrarEvento(int inv, const QString &tipo, const QString &que, const QString &detalle);

    // Fecha de una fila (para el filtro)
    QDateTime fecha(int fila) const { return m_registros.at(fila).cuando; }

signals:
    void usuarioChanged();

private:
    void cargar();
    void guardar() const;

    QList<Registro> m_registros;     // el más nuevo, el primero
    QString m_fichero;
    QString m_usuario;
    int m_siguienteId = 1;
};

// Filtros de la pantalla Historial (S6: QSortFilterProxyModel)
class FiltroHistorial : public QSortFilterProxyModel
{
    Q_OBJECT
    Q_PROPERTY(QString tipo READ tipo WRITE setTipo NOTIFY filtroChanged)   // "Todos" o un tipo
    Q_PROPERTY(int inv READ inv WRITE setInv NOTIFY filtroChanged)          // 0 = todos
    Q_PROPERTY(int dias READ dias WRITE setDias NOTIFY filtroChanged)       // 1 = hoy, 7, 30

public:
    explicit FiltroHistorial(QObject *parent = nullptr) : QSortFilterProxyModel(parent) {}

    QString tipo() const { return m_tipo; }
    int inv() const { return m_inv; }
    int dias() const { return m_dias; }
    void setTipo(const QString &tipo);
    void setInv(int inv);
    void setDias(int dias);

signals:
    void filtroChanged();

protected:
    bool filterAcceptsRow(int fila, const QModelIndex &padre) const override;

private:
    QString m_tipo = "Todos";
    int m_inv = 0;
    int m_dias = 7;
};

#endif // HISTORIAL_H
