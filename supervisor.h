// Supervisor: la lógica de la aplicación (RF-02, RF-05, RF-09).
//  · Vigila los simuladores y activa / resuelve las alarmas (helada, bomba averiada,
//    sensor sin datos, corte de agua).
//  · Apunta en el historial las alarmas, las órdenes y los cambios de modo.
//  · Cuenta el tiempo que cada invernadero lleva en manual.
#ifndef SUPERVISOR_H
#define SUPERVISOR_H

#include <QObject>
#include <QDateTime>
#include <QTimer>
#include <QStringList>
#include <QVariantList>
#include "simulador_invernadero.h"
#include "historial.h"

class Supervisor : public QObject
{
    Q_OBJECT

    // ── Alarma principal: la que sale en la barra de arriba ──
    // (primero las activas, luego las resueltas sin reconocer, luego las reconocidas)
    Q_PROPERTY(int numAlarmas       READ numAlarmas    NOTIFY alarmasCambiadas)
    Q_PROPERTY(int estado           READ estado        NOTIFY alarmasCambiadas)  // 0 ninguna · 1 activa · 2 reconocida · 3 resuelta sin reconocer
    Q_PROPERTY(QString titulo       READ titulo        NOTIFY alarmasCambiadas)  // HELADA, BOMBA AVERIADA…
    Q_PROPERTY(int invernadero      READ invernadero   NOTIFY alarmasCambiadas)
    Q_PROPERTY(QString detalle      READ detalle       NOTIFY alarmasCambiadas)  // «interior 4,8 °C (umbral 5 °C)»
    Q_PROPERTY(QString accion       READ accion        NOTIFY alarmasCambiadas)  // acción recomendada
    Q_PROPERTY(QString desde        READ desde         NOTIFY alarmasCambiadas)  // hora de inicio
    Q_PROPERTY(QString reconocidaPor READ reconocidaPor NOTIFY alarmasCambiadas)
    Q_PROPERTY(bool critica         READ critica       NOTIFY alarmasCambiadas)  // la helada abre la ventana emergente
    Q_PROPERTY(bool silenciada      READ silenciada    NOTIFY alarmasCambiadas)
    Q_PROPERTY(QString ultima       READ ultima        NOTIFY alarmasCambiadas)  // última alarma cerrada

    // ── Por invernadero (posición 0, 1 y 2) ──
    Q_PROPERTY(QStringList avisos       READ avisos        NOTIFY alarmasCambiadas)  // "" = sin alarma
    Q_PROPERTY(QVariantList heladas     READ heladas       NOTIFY alarmasCambiadas)  // true si hay helada sin resolver
    Q_PROPERTY(QStringList tiemposManual READ tiemposManual NOTIFY manualCambiado)   // «1 h 5 min»
    Q_PROPERTY(QVariantList minutosManual READ minutosManual NOTIFY manualCambiado)

public:
    Supervisor(const QList<SimuladorInvernadero *> &sims, Historial *historial, QObject *parent = nullptr);

    int numAlarmas() const { return m_alarmas.size(); }
    int estado() const;
    QString titulo() const;
    int invernadero() const;
    QString detalle() const;
    QString accion() const;
    QString desde() const;
    QString reconocidaPor() const;
    bool critica() const;
    bool silenciada() const { return m_silenciada; }
    QString ultima() const { return m_ultima; }

    QStringList avisos() const;
    QVariantList heladas() const;
    QStringList tiemposManual() const;
    QVariantList minutosManual() const;

    // «Enterado» sobre la alarma principal (RF-09: queda quién la reconoce)
    Q_INVOKABLE void reconocer(const QString &usuario);
    // «Silenciar»: quita el aviso sonoro, la alarma sigue
    Q_INVOKABLE void silenciar();

    // Umbral de la alarma de helada de un invernadero (lo pone Consignas)
    void ponerUmbralHelada(int inv, double umbral);

signals:
    void alarmasCambiadas();
    void manualCambiado();

private:
    struct Alarma {
        QString tipo;          // HELADA, BOMBA AVERIADA, SENSOR SIN DATOS, CORTE DE AGUA
        int inv;               // 1, 2 o 3
        int estado;            // 1 activa · 2 reconocida · 3 resuelta sin reconocer
        QDateTime inicio;
        QString detalle;
        QString reconocidaPor;
        int idHistorial;
    };

    void revisar(int i);       // mira los datos de un simulador · CAMBIO SIMULADOR
    void comprobar(int inv, const QString &tipo, bool hay, const QString &detalle);
    void apuntarOrden(int i, const QString &equipo, bool cumplida, const QString &motivo);
    void apuntarModo(int i);
    QString estadoEquipo(int i, const QString &equipo) const;   // CAMBIO SIMULADOR
    int buscar(int inv, const QString &tipo) const;   // alarma sin resolver de ese tipo, o -1
    int principal() const;                            // posición de la alarma principal, o -1
    void cerrar(int k, const QString &comoAcaba);

    QList<SimuladorInvernadero *> m_sims;
    Historial *m_historial;
    QList<Alarma> m_alarmas;          // alarmas que aún no están cerradas
    bool m_silenciada = false;
    QString m_ultima;
    QDateTime m_inicioManual[3];
    QTimer m_reloj;                   // refresca el tiempo en manual
    QTimer m_pitido;                  // pitido mientras haya una alarma activa sin silenciar
    double m_umbralHelada[3] = {5, 5, 5};   // °C, de Consignas
};

#endif // SUPERVISOR_H
