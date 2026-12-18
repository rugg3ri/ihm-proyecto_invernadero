# Prototipo QML · versión final (entrega 4)

Sin lógica: datos fijos en ListModel / arrays. Abrir `invernadero.pro` en Qt Creator y ejecutar.
Incluye los 15 cambios de la «Evaluación con usuarios» del documento de la entrega 4.

## Teclas para probar
- **F2** cambia entre PC (1920×1080, José Luis · Ingeniero) y panel de la caseta
  (1024×600, Antonio · Operario). En el panel el menú solo tiene Vista general e Historial.
- **F3** pasa la alarma de helada por sus estados: activa → reconocida → resuelta sin reconocer → sin alarmas.
- **F4** cambia el modo del invernadero seleccionado sin pedir confirmación (en la pantalla sí la pide).

## Qué se ve al abrir
- Inv. 1 normal, Inv. 2 con **helada activa** (ventana emergente hasta pulsar «Enterado») e Inv. 3 en **manual** desde hace más de 2 h.
- Fila 1: barra de alarmas con contador, estado, «Silenciar», «Enterado» y «Ver Inv. 2».
- Fila 2: invernaderos (con ⚠ o ✋ si algo es anormal) y el modo; en manual, franja ámbar con el tiempo y aviso a las 2 h.
- «Cambiar usuario»: lista de usuarios; el ingeniero pide PIN (**1234** en el prototipo). Sin sesión, «Enterado» pide el usuario.

## Pantallas
- **Vista general**: toda la tarjeta se puede pulsar.
- **Detalle**: temperatura interior con su umbral y acción recomendada si hay helada; una válvula por sector;
  ventanas y mallas con selector 0–100 %; abrir ventanas con helada pide confirmación;
  cada orden sale como «⏳ Orden enviada…» y luego el estado (la bomba falla la primera vez para ver «Reintentar»).
- **Historial**: estados Activa, Reconocida, Resuelta y Resuelta sin reconocer; cambios con valor anterior → nuevo; cada fila abre su detalle.
- **Tendencias**: dos ejes, selector de sector y marca de alarma con su ficha (al pasar el ratón o tocarla) y enlace al historial.
- **Programación del riego**: tipo y sector en el panel de edición, aviso de solape con «Guardar» desactivado y confirmación al guardar.
  Desde Tendencias, «Ir a programación del sector N >» abre ese riego ya seleccionado (CU3).
- **Consignas**: bloqueadas sin sesión de ingeniero, rango permitido en cada valor, error si la máxima no supera la mínima,
  confirmación con valor anterior → nuevo y «Último cambio».

## Archivos
`estilo/Style.qml`: colores y medidas · `estilo/Estado.qml`: invernadero, modos, alarma y usuario compartidos ·
`Tarjeta.qml`: recuadro con título · `BotonSeleccion.qml`: botón marcado/no marcado ·
`Confirmacion.qml`: diálogo «acción / Cancelar» en castellano · `DialogoUsuario.qml`: cambiar usuario con PIN ·
`VentanaAlarma.qml`: ventana emergente de alarma crítica.

Capturas en `capturas_final/`.
