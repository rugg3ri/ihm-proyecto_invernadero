# Invernaderos · Aplicación de supervisión (entrega 5)

Proyecto de IHM, Tema A: invernadero automatizado.
Grupo: Roberto Noguera, Iván Tortajada, Vicente Milara y Sergio Criado.

Interfaz en Qt Quick (QML) y lógica en C++, conectada a un simulador de los tres invernaderos.

## Requisitos

- **Qt 6.12** o superior (probado con **Qt 6.12.1 · MinGW 64-bit** en Windows) y Qt Creator.
  Con Qt 6.11 la pantalla de Tendencias no carga: usa partes de Qt Graphs más nuevas.
- Módulos: Qt Quick, Qt Quick Controls 2, Qt Widgets (vienen con Qt) y **Qt Graphs**
  (se marca en Qt Maintenance Tool, dentro de la versión de Qt, en «Additional Libraries»).

## Compilar y ejecutar

1. Clonar el repositorio y situarse en la versión de la entrega:
   ```
   git clone https://github.com/rugg3ri/ihm-proyecto_invernadero
   cd ihm-proyecto_invernadero
   git checkout entrega5
   ```
2. Abrir `invernadero.pro` en Qt Creator.
3. Elegir el kit «Desktop Qt 6.12.x MinGW 64-bit» y pulsar *Configure Project*.
4. Compilar y ejecutar con **Ctrl+R**.

La aplicación se abre maximizada en modo PC (1920×1080). Con **F2** pasa al panel de la caseta (1024×600).

## Datos que guarda

En la carpeta del ejecutable (por ejemplo `build/.../debug/`) crea y actualiza:
`historial.csv` (alarmas y eventos), `medidas.csv` (últimos 7 días para Tendencias),
`programa.csv` (riegos y abonados) y `consignas.csv`.
Las medidas solo se toman con la aplicación abierta (una cada 10 s); los ratos sin medidas
salen en Tendencias como franjas grises «sin registro». Para empezar desde cero basta con borrar los ficheros.

## Usuarios

- **Antonio** · Operario · sin PIN.
- **José Luis** · Ingeniero · PIN **1234**. Solo él puede cambiar las consignas.

## Provocar fallos (demostración)

- **F9** (o Ctrl+Mayús+F): ventana para provocar y arreglar fallos en cualquier invernadero.
- En el invernadero seleccionado: **F5** helada · **F6** bomba averiada · **F7** sensor sin datos ·
  **F8** corte de agua. Pulsando otra vez la misma tecla, el fallo se arregla.
- Mientras haya una alarma activa sin silenciar, suena el pitido del sistema
  (cada segundo con la helada y cada 2 segundos con el resto).

## Simulador

`simulador_invernadero.h/.cpp` es un simulador **provisional hecho por el grupo**, porque todavía
no tenemos el del profesor. Imita su forma: una clase C++ con propiedades y señales expuesta a QML.
Para cambiarlo, solo hay que tocar los sitios marcados con `CAMBIO SIMULADOR`.

## Archivos

- `main.cpp`: crea el simulador y la lógica, y los pasa a QML.
- `supervisor.h/.cpp`: alarmas (helada, bomba, sensor, agua), tiempo en manual y pitido.
- `historial.h/.cpp`: historial de alarmas y eventos, y sus filtros.
- `medidas.h/.cpp`: medidas para Tendencias.
- `programacion.h/.cpp`: programación del riego y del abonado.
- `consignas.h/.cpp`: consignas de clima y umbral de helada.
- `estilo/Style.qml`: colores y medidas · `estilo/Estado.qml`: estado compartido por las pantallas.
- Pantallas: `VistaGeneral.qml`, `DetalleInvernadero.qml`, `Historial.qml`, `Tendencias.qml`,
  `ProgramacionRiego.qml`, `Consignas.qml`.
- Comunes: `BarraAlarmas.qml`, `FilaInvernaderos.qml`, `MenuLateral.qml`, `VentanaAlarma.qml`,
  `VentanaFallos.qml`, `Confirmacion.qml`, `DialogoUsuario.qml`, `Tarjeta.qml`, `BotonSeleccion.qml`.
