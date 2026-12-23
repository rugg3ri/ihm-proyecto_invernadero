// ============================================================================
//  SIMULADOR PROVISIONAL · NO ES EL DEL PROFESOR
//  Lo hemos hecho nosotros para poder programar la aplicación mientras llega
//  el simulador oficial. Imita su forma: una clase C++ con propiedades y
//  señales que se expone a QML.
//  Cuando llegue el del profesor: se quitan este archivo y su .cpp del .pro y
//  solo se cambian los sitios marcados con «CAMBIO SIMULADOR».
// ============================================================================
#ifndef SIMULADORINVERNADERO_H
#define SIMULADORINVERNADERO_H

#include <QObject>
#include <QTimer>

class SimuladorInvernadero : public QObject
{
    Q_OBJECT

    // ── Sensores (solo lectura) · se actualizan cada segundo ──
    Q_PROPERTY(double tempInterior    READ tempInterior    NOTIFY datosCambiados)
    Q_PROPERTY(double humedadInterior READ humedadInterior NOTIFY datosCambiados)
    Q_PROPERTY(double tempExterior    READ tempExterior    NOTIFY datosCambiados)
    Q_PROPERTY(double humedadExterior READ humedadExterior NOTIFY datosCambiados)
    Q_PROPERTY(double radiacion       READ radiacion       NOTIFY datosCambiados)
    Q_PROPERTY(double humedadSuelo1   READ humedadSuelo1   NOTIFY datosCambiados)
    Q_PROPERTY(double humedadSuelo2   READ humedadSuelo2   NOTIFY datosCambiados)
    Q_PROPERTY(double humedadSuelo3   READ humedadSuelo3   NOTIFY datosCambiados)
    Q_PROPERTY(bool sensorTempOk      READ sensorTempOk    NOTIFY datosCambiados)   // false = sensor sin datos
    Q_PROPERTY(bool hayAgua           READ hayAgua         NOTIFY datosCambiados)   // presión en la red de riego
    Q_PROPERTY(bool bombaEnFallo      READ bombaEnFallo    NOTIFY datosCambiados)   // señal de avería de la bomba

    // ── Actuadores (solo lectura: se cambian con las órdenes) ──
    Q_PROPERTY(bool bomba       READ bomba       NOTIFY actuadoresCambiados)
    Q_PROPERTY(bool valvula1    READ valvula1    NOTIFY actuadoresCambiados)
    Q_PROPERTY(bool valvula2    READ valvula2    NOTIFY actuadoresCambiados)
    Q_PROPERTY(bool valvula3    READ valvula3    NOTIFY actuadoresCambiados)
    Q_PROPERTY(bool calefaccion READ calefaccion NOTIFY actuadoresCambiados)
    Q_PROPERTY(int ventanas     READ ventanas    NOTIFY actuadoresCambiados)       // 0–100 %
    Q_PROPERTY(int mallas       READ mallas      NOTIFY actuadoresCambiados)       // 0–100 %

    // ── Modo ──
    Q_PROPERTY(bool manual READ manual NOTIFY modoCambiado)

    // ── Fallos provocados (para la demostración) ──
    Q_PROPERTY(bool falloHelada  READ falloHelada  NOTIFY fallosCambiados)
    Q_PROPERTY(bool falloBomba   READ falloBomba   NOTIFY fallosCambiados)
    Q_PROPERTY(bool falloSensor  READ falloSensor  NOTIFY fallosCambiados)
    Q_PROPERTY(bool falloAgua    READ falloAgua    NOTIFY fallosCambiados)

public:
    explicit SimuladorInvernadero(int numero, QObject *parent = nullptr);

    double tempInterior() const    { return m_tempInterior; }
    double humedadInterior() const { return m_humedadInterior; }
    double tempExterior() const    { return m_tempExterior; }
    double humedadExterior() const { return m_humedadExterior; }
    double radiacion() const       { return m_radiacion; }
    double humedadSuelo1() const   { return m_suelo[0]; }
    double humedadSuelo2() const   { return m_suelo[1]; }
    double humedadSuelo3() const   { return m_suelo[2]; }
    bool sensorTempOk() const      { return !m_falloSensor; }
    bool hayAgua() const           { return !m_falloAgua; }
    bool bombaEnFallo() const      { return m_falloBomba; }

    bool bomba() const       { return m_bomba; }
    bool valvula1() const    { return m_valvula[0]; }
    bool valvula2() const    { return m_valvula[1]; }
    bool valvula3() const    { return m_valvula[2]; }
    bool calefaccion() const { return m_calefaccion; }
    int ventanas() const     { return m_ventanas; }
    int mallas() const       { return m_mallas; }

    bool manual() const { return m_manual; }

    bool falloHelada() const { return m_falloHelada; }
    bool falloBomba() const  { return m_falloBomba; }
    bool falloSensor() const { return m_falloSensor; }
    bool falloAgua() const   { return m_falloAgua; }

    // ── Órdenes: el equipo responde 1,5 s después (ordenCumplida u ordenFallida) ──
    Q_INVOKABLE void ponerManual(bool manual);
    Q_INVOKABLE void ordenBomba(bool encender);
    Q_INVOKABLE void ordenValvula(int sector, bool abrir);      // sector 1, 2 o 3
    Q_INVOKABLE void ordenCalefaccion(bool encender);
    Q_INVOKABLE void ordenVentanas(int porcentaje);
    Q_INVOKABLE void ordenMallas(int porcentaje);

    // Riego programado (lo manda Programacion a su hora, solo en automático):
    // el sector se riega esos minutos aunque el suelo no esté seco
    Q_INVOKABLE void regarProgramado(int sector, int minutos);

    // Consignas de clima del controlador automático (las manda Consignas al guardar)
    Q_INVOKABLE void ponerConsignas(int tMin, int tMax, int mallas);

    // ── Provocar fallos (true = empieza, false = se arregla) ──
    Q_INVOKABLE void provocarHelada(bool activo);
    Q_INVOKABLE void provocarFalloBomba(bool activo);
    Q_INVOKABLE void provocarFalloSensor(bool activo);
    Q_INVOKABLE void provocarCorteAgua(bool activo);

signals:
    void datosCambiados();
    void actuadoresCambiados();
    void modoCambiado();
    void fallosCambiados();
    void ordenCumplida(QString equipo);
    void ordenFallida(QString equipo, QString motivo);

private slots:
    void paso();                 // cada segundo: el clima y el suelo evolucionan

private:
    void controlAutomatico();    // lo que hace el controlador en modo automático

    int m_numero;
    QTimer m_reloj;

    double m_tempInterior;
    double m_humedadInterior = 70;
    double m_tempExterior;
    double m_humedadExterior = 75;
    double m_radiacion = 400;
    double m_suelo[3];

    bool m_bomba = false;
    bool m_valvula[3] = {false, false, false};
    bool m_calefaccion = false;
    int m_ventanas = 0;
    int m_mallas = 0;
    bool m_manual = false;
    int m_riegoProgramado[3] = {0, 0, 0};   // segundos de riego programado que quedan
    int m_tMin = 14;                         // consignas del controlador
    int m_tMax = 28;
    int m_radiacionMallas = 600;

    bool m_falloHelada = false;
    bool m_falloBomba = false;
    bool m_falloSensor = false;
    bool m_falloAgua = false;
};

#endif // SIMULADORINVERNADERO_H
