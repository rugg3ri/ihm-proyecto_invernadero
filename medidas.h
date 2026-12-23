// Medidas para la pantalla Tendencias (RF-08, CU3).
//  · Cada 10 s apunta lo que miden los tres invernaderos (temperaturas, humedades, radiación).
//  · Lo guarda en medidas.csv (junto al ejecutable) para que haya datos de días anteriores.
//  · Rellena las series de la gráfica (Qt Graphs) con el rango de tiempo elegido.
//  · Da las alarmas del historial que caen dentro del rango (marcas rojas de la gráfica).
#ifndef MEDIDAS_H
#define MEDIDAS_H

#include <QObject>
#include <QDateTime>
#include <QTimer>
#include <QStringList>
#include <QVariantList>
#include <QtGraphs/QXYSeries>
#include "simulador_invernadero.h"
#include "historial.h"

// Una medida de un invernadero en un momento
struct Muestra {
    QDateTime cuando;
    int inv;                 // 1, 2 o 3
    double valores[7];       // en el orden de la lista «variables»
};

class Medidas : public QObject
{
    Q_OBJECT

    // Rango que se está viendo: lo usa el eje de tiempo de la gráfica
    Q_PROPERTY(QDateTime desde READ desde NOTIFY rangoCambiado)
    Q_PROPERTY(QDateTime hasta READ hasta NOTIFY rangoCambiado)
    Q_PROPERTY(QString formatoHora READ formatoHora NOTIFY rangoCambiado)   // «H:mm» o «dd/MM»
    Q_PROPERTY(QString textoRango READ textoRango NOTIFY rangoCambiado)     // «últimos 10 min», «12/12 – 18/12»
    Q_PROPERTY(int marcasTiempo READ marcasTiempo NOTIFY rangoCambiado)     // divisiones del eje de tiempo

    // Días que se pueden elegir en «A medida» (Hoy, Ayer, 18/12…)
    Q_PROPERTY(QStringList dias READ dias NOTIFY rangoCambiado)

    // Nombres de las variables (para los ComboBox de la leyenda)
    Q_PROPERTY(QStringList variables READ variables CONSTANT)

public:
    // Variables que se guardan (posición en «valores»)
    enum Variable { TempInterior, TempExterior, HumedadAire, Radiacion, Suelo1, Suelo2, Suelo3 };
    Q_ENUM(Variable)

    Medidas(const QList<SimuladorInvernadero *> &sims, Historial *historial,
            const QString &fichero, QObject *parent = nullptr);

    QDateTime desde() const { return m_desde; }
    QDateTime hasta() const { return m_hasta; }
    QString formatoHora() const;
    QString textoRango() const;
    int marcasTiempo() const;
    QStringList dias() const;
    QStringList variables() const;

    // Rango «en vivo»: los últimos N minutos (se mueve con cada medida nueva)
    Q_INVOKABLE void ponerUltimos(int minutos);
    // Rango «a medida»: de un día a otro (posiciones de la lista «dias»)
    Q_INVOKABLE void ponerDias(int desdeDia, int hastaDia);

    // Rellena una serie de la gráfica con la variable de un invernadero.
    // Para la humedad del suelo se elige el sector (1, 2 o 3).
    Q_INVOKABLE void rellenar(QXYSeries *serie, int inv, int variable, int sector) const;

    // Línea horizontal de un umbral (p. ej. 5 °C de helada) de punta a punta del rango
    Q_INVOKABLE void umbral(QXYSeries *serie, double valor) const;

    // Alarmas del historial dentro del rango, para las marcas de la gráfica (inv 0 = los tres).
    // anchoEtiqueta: lo que ocupa una etiqueta, en tanto por uno del ancho de la gráfica.
    // Cada una: pos (0 = izquierda, 1 = derecha), fila (0–2, para que las etiquetas no se monten),
    // completa (false = no cabe: solo «⚠»), izquierda (etiqueta a la izquierda de la línea),
    // inv, titulo, que, cuando, estado, quien, detalle
    Q_INVOKABLE QVariantList alarmas(int inv, double anchoEtiqueta) const;

    // Tramos sin datos dentro del rango, para pintarlos como franjas grises (inv 0 = los tres).
    // Cada uno: desde, hasta (0–1), fila (0 = aplicación cerrada, 1–3 = invernadero), texto.
    // variable2 = -1 si solo se ve una variable.
    Q_INVOKABLE QVariantList huecos(int inv, int variable1, int variable2, int sector) const;

signals:
    void rangoCambiado();
    void nuevaMedida();      // la gráfica se vuelve a pintar

private slots:
    void medir();

private:
    void cargar();
    void guardar(const Muestra &m) const;
    int columna(int variable, int sector) const { return variable == 4 ? Suelo1 + sector - 1 : variable; }
    double posicion(const QDateTime &cuando) const;     // 0 = principio del rango, 1 = final
    QVariantMap tramo(const QDateTime &de, const QDateTime &a, int fila, const QString &texto) const;

    QList<SimuladorInvernadero *> m_sims;
    Historial *m_historial;
    QList<Muestra> m_muestras;     // de la más antigua a la más nueva
    QString m_fichero;
    QTimer m_timer;

    int m_minutos = 10;            // 0 = rango a medida (no se mueve)
    QDateTime m_desde;
    QDateTime m_hasta;
};

#endif // MEDIDAS_H
