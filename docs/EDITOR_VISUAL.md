# Editor visual · navegación y Racing

## Navegar
En un proyecto 3D, selecciona una instancia sin modificar la cámara. Usa **Centrar** para encuadrar su geometría y **Ver área** para ver el módulo completo. Haz clic en la vista para darle foco; WASD y las flechas desplazan la cámara, Q/E ajustan la altura. Botón derecho para orbitar, rueda para zoom, botón central o Mano/arrastre para desplazar.

## Racing
- **Mundos → Ver mapa del recorrido**: trazado base completo y ubicaciones calculadas de restaurantes. Haz clic para consultar la distancia y pulsa **Probar desde el punto del mapa**. La prueba aislada usa el motor de carreras, energía completa y no guarda progreso. **Ver módulo 3D** vuelve a los objetos repetidos editables.
- **Menús → Inicio de Racing**: muestra la interfaz nativa. Selecciona un botón, modifica texto, posición, dimensiones o acento. Las acciones originales se conservan. Se guarda en NLS y se exporta con el juego. Elementos adicionales conserva el editor general.
- **Personajes / Animaciones**: acceso al vehículo, modelo de perro y obstáculos, densidad de tráfico y cápsulas de peatones y cinemáticas.
- **Eventos**: parámetros originales del motor y reglas adicionales del modo individual.
- **Laboratorio 3D**: acceso directo a instalación de TripoSR con confirmación. Los recursos generados se incorporan a la biblioteca.

## Alcance
El mapa es esquemático y el tramo de prueba no es una edición libre del mundo completo. Aún no hay colocación de instancias únicas por kilometraje, edición individual de restaurantes, sustitución de mallas y clips de civiles/conductor, edición nativa de todas las pantallas ni reglas personalizadas autoritativas en LAN. No se alteraron las mecánicas existentes. La prueba `tests/editor_visual.gd` comprueba el primer incremento en los flujos de distribución.
