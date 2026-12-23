// Programación del riego y del abonado (RF-07, CU4).
// Guarda los programas en programa.csv (junto al ejecutable) y, en modo automático,
// manda regar cada sector a su hora (el abonado va por el mismo goteo).
#ifndef PROGRAMACION_H
#define PROGRAMACION_H

#include <QObject>
#include <QTimer>
#include <QTime>
#include <QVariantList>

class SimuladorInvernadero;
class Historial;

// Un riego o abonado: un día de la semana, a una hora, en un sector
struct Programa {
    int id;
    int inv;            // 1, 2 o 3
    int sector;         // 1, 2 o 3
    int dia;            // 0 = lunes … 6 = domingo
    QTime hora;
    int minutos;
    QString tipo;       // "Riego" o "Abonado"
};

class Programacion : public QObject
{
    Q_OBJECT
    // calendario[inv-1][sector-1][dia] = lista de bloques { id, tipo, hora, minutos, texto }
    // Se vuelve a leer en QML cada vez que cambia algo (NOTIFY)
    Q_PROPERTY(QVariantList calendario READ calendario NOTIFY cambiado)

public:
    Programacion(QList<SimuladorInvernadero*> sims, Historial *historial,
                 const QString &fichero, QObject *parent = nullptr);

    QVariantList calendario() const;

    // dias: 7 valores true/false (L, M, X, J, V, S, D). Devuelve cuántos ha creado.
    Q_INVOKABLE int anadir(int inv, const QString &tipo, int sector, int hora, int minuto,
                           int minutos, const QVariantList &dias);
    Q_INVOKABLE void cambiar(int id, const QString &tipo, int sector, int hora, int minuto, int minutos);
    Q_INVOKABLE void borrar(int id);

    // "" si se puede guardar; si no, con qué se solapa. ignorar: id del que se está editando (o -1)
    Q_INVOKABLE QString solape(int inv, int sector, int hora, int minuto, int minutos,
                               const QVariantList &dias, int ignorar) const;
    // Un bloque por su id (para seleccionarlo): { id, tipo, sector, dia, hora, minuto, minutos, texto }
    Q_INVOKABLE QVariantMap bloque(int id) const;
    // El primer riego de un sector (para llegar desde Tendencias). id = -1 si no hay
    Q_INVOKABLE QVariantMap primero(int inv, int sector) const;

signals:
    void cambiado();

private slots:
    void comprobarHora();       // cada vez que empieza un minuto

private:
    int buscar(int id) const;
    QString texto(const Programa &p) const;
    void ponerEnHora();
    void cargar();
    void guardar() const;
    void porDefecto();

    QList<SimuladorInvernadero*> m_sims;
    Historial *m_historial;
    QString m_fichero;
    QList<Programa> m_programas;
    int m_siguienteId = 1;
    QTimer m_reloj;
};

#endif // PROGRAMACION_H
