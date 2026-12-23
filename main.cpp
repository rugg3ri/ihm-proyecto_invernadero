#include <QApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include "simulador_invernadero.h"
#include "historial.h"
#include "supervisor.h"
#include "medidas.h"
#include "programacion.h"
#include "consignas.h"

int main(int argc, char *argv[])
{
    // Las medidas del diseño están en píxeles reales (RNF-03: 1920×1080 y 1024×600).
    // Sin esto, con el escalado de Windows (125 %, 150 %…) la interfaz no cabe en la pantalla.
    qputenv("QT_ENABLE_HIGHDPI_SCALING", "0");

    // QApplication (y no QGuiApplication) para poder usar QApplication::beep() en las alarmas
    QApplication app(argc, argv);

    // ── Simulador ── CAMBIO SIMULADOR
    // De momento es nuestro simulador provisional: uno por invernadero.
    // Cuando llegue el del profesor, solo se cambian estas líneas y estilo/Estado.qml.
    SimuladorInvernadero inv1(1);
    SimuladorInvernadero inv2(2);
    SimuladorInvernadero inv3(3);

    // ── Lógica de la aplicación ──
    // Historial guardado en historial.csv, en la carpeta del ejecutable
    Historial historial(QCoreApplication::applicationDirPath() + "/historial.csv");
    FiltroHistorial historialFiltrado;
    historialFiltrado.setSourceModel(&historial);
    Supervisor supervisor({&inv1, &inv2, &inv3}, &historial);
    // Medidas para Tendencias: cada 10 s, guardadas en medidas.csv (7 días)
    Medidas medidas({&inv1, &inv2, &inv3}, &historial, QCoreApplication::applicationDirPath() + "/medidas.csv");
    // Programación del riego y abonado (RF-07), guardada en programa.csv
    Programacion programacion({&inv1, &inv2, &inv3}, &historial, QCoreApplication::applicationDirPath() + "/programa.csv");
    // Consignas de clima y umbral de helada (RF-07), guardadas en consignas.csv
    Consignas consignas({&inv1, &inv2, &inv3}, &supervisor, &historial, QCoreApplication::applicationDirPath() + "/consignas.csv");

    QQmlApplicationEngine engine;

    // Se pasan a QML antes de cargar main.qml (S3: setContextProperty)
    engine.rootContext()->setContextProperty("inv1", &inv1);
    engine.rootContext()->setContextProperty("inv2", &inv2);
    engine.rootContext()->setContextProperty("inv3", &inv3);

    engine.rootContext()->setContextProperty("historial", &historial);
    engine.rootContext()->setContextProperty("historialFiltrado", &historialFiltrado);
    engine.rootContext()->setContextProperty("supervisor", &supervisor);
    engine.rootContext()->setContextProperty("medidas", &medidas);
    engine.rootContext()->setContextProperty("programacion", &programacion);
    engine.rootContext()->setContextProperty("consignas", &consignas);

    const QUrl url(QStringLiteral("qrc:/main.qml"));
    QObject::connect(
        &engine, &QQmlApplicationEngine::objectCreated, &app,
        [url](QObject *obj, const QUrl &objUrl) {
            if (!obj && url == objUrl)
                QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection);
    engine.load(url);

    return app.exec();
}
