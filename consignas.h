// Consignas de clima y umbral de helada de cada invernadero (RF-07, RF-09, CU4).
// Se guardan en consignas.csv (junto al ejecutable). Al guardar se aplican al
// controlador del invernadero (simulador) y al Supervisor (alarma de helada).
#ifndef CONSIGNAS_H
#define CONSIGNAS_H

#include <QObject>
#include <QVariantList>
#include <QDateTime>

class SimuladorInvernadero;
class Supervisor;
class Historial;

// Las consignas de un invernadero
struct Consigna {
    int tMin = 14;          // °C: por debajo, calefacción
    int tMax = 28;          // °C: por encima, ventanas abiertas
    int humedad = 70;       // % objetivo
    int mallas = 600;       // W/m²: a partir de aquí, mallas desplegadas
    int helada = 5;         // °C: umbral de la alarma de helada
    QDateTime cuando;       // último cambio
    QString quien;
    QString cambio;         // "Umbral de helada: 3 → 5 °C"
};

class Consignas : public QObject
{
    Q_OBJECT
    // valores[inv-1] = { tMin, tMax, humedad, mallas, helada, ultimaFecha, ultimoCambio }
    Q_PROPERTY(QVariantList valores READ valores NOTIFY cambiado)

public:
    Consignas(QList<SimuladorInvernadero*> sims, Supervisor *supervisor, Historial *historial,
              const QString &fichero, QObject *parent = nullptr);

    QVariantList valores() const;

    // Devuelve false (y no guarda nada) si los valores no son coherentes
    Q_INVOKABLE bool guardar(int inv, int tMin, int tMax, int humedad, int mallas, int helada);

signals:
    void cambiado();

private:
    void aplicar(int i);        // al simulador y al Supervisor
    void cargar();
    void escribir() const;

    QList<SimuladorInvernadero*> m_sims;
    Supervisor *m_supervisor;
    Historial *m_historial;
    QString m_fichero;
    Consigna m_consignas[3];
};

#endif // CONSIGNAS_H
