QT += quick quickcontrols2 graphs widgets   # graphs: Qt Graphs (gráfica de Tendencias) · widgets: pitido de las alarmas (QApplication::beep)

CONFIG += c++17

SOURCES += main.cpp simulador_invernadero.cpp historial.cpp supervisor.cpp medidas.cpp programacion.cpp consignas.cpp
HEADERS += simulador_invernadero.h historial.h supervisor.h medidas.h programacion.h consignas.h

RESOURCES += recursos.qrc