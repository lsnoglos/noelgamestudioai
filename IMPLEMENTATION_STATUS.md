# Estado de implementación · evolución gráfica

Godot 4.7.2 y NLS 1. [Guía](docs/INICIO.md) · [Comparativa](docs/COMPARATIVA.md) · [Qwen](docs/QWEN.md)

## Multijugador LAN

La rama de multijugador añade ENet/UDP, salas de 2 a 4 pilotos, descubrimiento, conexión por IPv4, clasificación y simulación autoritativa de carreras. La operación lan.configure y el panel Multijugador comparten política NLS; el modo individual se conserva. Web omite LAN. La infraestructura de salas es general, pero los otros controladores todavía requieren adaptadores. La economía de sala es independiente, no hay migración de anfitrión ni servidores externos. [Guía](docs/LAN.md) · [Pruebas](TEST_REPORT.md).

## Servicios de ruta

Hay siete [cápsulas de ruta](docs/RUTA.md) compartidas por los proyectos que usan conducción. La plantilla las instala en los cuatro circuitos. Se pueden agregar a copias anteriores desde Cápsulas o mediante route.install y route.set con revisión y deshacer. El distribuidor conserva el identificador de partida de la muestra Alpha 6. La migración requiere acceso al guardado. Las firmas de depuración en Android pueden ser distintas.

La visita se representa en el simulador y el juego. El trazado de las bahías se deriva de la longitud y disponibilidad de energía. La animación utiliza un personaje procedural y una puerta adicional sobre la carrocería fija. El comercio se limita al menú editable de seis productos. Los peatones siguen aceras y cruces de la ruta. Al reanudar se vuelve a generar el tráfico. Los proyectos 2D mantienen su controlador propio.

El catálogo 3D tiene 24 cápsulas versionadas, filtradas por compatibilidad del proyecto. Se admiten mapas PNG por instancia y cinco perfiles. La plantilla Racing usa diez GLB del catálogo de Blender y las cápsulas compartidas. El asistente combina plantillas y recursos registrados. Se mantienen las herramientas independientes de personajes, eventos, audio, misiones y controles. Estas últimas aún no se exponen todas como cápsulas individuales. Las operaciones 2D siguen usando su registro especializado.

Hay 14 tipos de receta y detalle configurable durante la generación. El generador de vehículos incluye geometría básica de asiento y tablero detrás de cristales tintados. Las variantes se crean antes de exportar. No hay cambio dinámico de mallas LOD, importación libre de HDRI, Terrain3D ni generación de cualquier género desde texto. Los cielos son dos panoramas CC0 y la opción procedural. El editor usa Compatibility, y el juego exportado puede solicitar Forward+ o Mobile. El perfil Equilibrado de Racing conserva Compatibility. La evidencia visual corresponde a esa opción.

---

## Entrega anterior · Noel Racing y autoría 2D

Corte del 14 de diciembre de 2026. Godot 4.7.2 y NLS 1. Se conservan los recorridos anteriores. La nueva plantilla permite editar, probar y exportar un juego de conducción vertical. Consulta las [pruebas](TEST_REPORT.md) y la [guía de uso](docs/INICIO.md).

## Cambios de esta entrega

| Área | Alcance |
| --- | --- |
| Lienzo y capas | Encuadre completo, previsualización bajo el cursor, límites y recorte, esquinas con proporción opcional, cuadrícula independiente y parallax al jugar. Lista con arrastre, bloqueo, duplicado con instancias, grupos y vistas Normal, Enfoque y Aislamiento. |
| Biblioteca y terreno | Filtros, fondo a medida, ocho fichas CC0 adicionales, pincel interpolado, rectángulo, relleno por vecindad y borrado. Hierba y tierra conectan verticalmente. Los demás bloques se alinean según el tamaño de pincel. Los suelos generan colisión. |
| Historia, áreas y misiones | Organizador de pasos y enlaces con condiciones y desvíos. Una etapa de jefe referencia un área preparada. En los proyectos generales se eligen medidas, ambiente, distancia y plantilla. En carreras se edita la longitud de la ruta. |
| Personajes | Reparto por área, roles, edición individual y de instancias de una misma ficha, acceso a animaciones e importación. Aliado, NPC y animal pueden ser personajes pasivos. El cruce de perros es un comportamiento de carreras. |
| Eventos e interfaz | Variables, comparaciones, ejecución única, cadenas y temporizadores. Fondos, PNG, textos, botones, paneles e indicadores se superponen a las cinco pantallas base con posición relativa y estilos. La disponibilidad de fuentes depende del sistema. |
| Controles | Desplazamiento de cámara, teclado, mando y control táctil. La inclinación usa acelerómetro, ajuste del punto neutro, sensibilidad y zona muerta. Sigue disponible la entrada por botones. |
| IA | Catálogo selectivo de herramientas y recursos. Las cinco operaciones de carreras crean circuitos, vehículos, tráfico, vegetación y taller. La lista de capacidades consultables es más amplia que la de operaciones ejecutables. CPU, híbrido o GPU, modelo preferido y recomendación según VRAM detectada. El paquete incluye Vulkan. CUDA requiere un servidor compatible instalado por separado. |

## Qué se puede hacer hoy

| Área | Alcance operativo |
| --- | --- |
| Inicio y proyectos | Inicio sin cargar un juego ni un modelo, alta independiente 2D o 3D, acceso a bibliotecas y configuración, recientes, búsqueda, ordenación, duplicado, retirada de referencias y envío a papelera con confirmación. Guardar, guardar como, Ctrl+S, deshacer, rehacer, área activa, vista, copias y recuperación. |
| NLS 1 | ZIP con documento, manifiesto, versiones, inventario, licencias y recursos deduplicados por hash. Se abre el formato anterior .noel y se guarda una copia NLS. [Contrato y límites](docs/NLS.md). |
| Edición 2D | Proyecto vacío y plantillas de plataformas, bosque y fortaleza. Resolución y área independientes. Arrastre, selección múltiple, desplazamiento, zoom, cuadrícula, pincel, mosaicos, rectángulos, transformaciones, grupos, copia entre áreas, bloqueo y visibilidad. Cámara fija o de seguimiento. Trece capas iniciales, hasta 256 por área, con orden, opacidad, parallax, velocidad y repetición. |
| Biblioteca y personajes 2D | 63 fichas en proyectos 2D nuevos. Las muestras anteriores pueden ampliarse con + Cielos. Personajes dibujados o importados, recortes por filas y columnas, pincel, borrador, relleno, tintado, espejo, capas de dibujo, duplicado y secuencias de fotogramas, velocidad, vista previa, exportación de hoja PNG, plantillas del proyecto y compartidas en el equipo. El comportamiento se conserva al cambiar la apariencia compatible. |
| Juego 2D | Movimiento con aceleración, carrera, salto variable, margen al salir de plataformas y memoria de pulsación. Sólidos, plataformas móviles, bloques, rebote, trampas, puerta y llave. Monedas, salud, vidas, puntos, bandera, escudo por tiempo o impactos, doble salto, velocidad, vuelo y pulso. Patrulla, salto, vuelo, persecución, ataques a distancia y jefe con dos fases. |
| Partida | Menú, dificultad, HUD, inventario básico, pausa, victoria, derrota, reinicio, transición y ronda siguiente con más enemigos y cambios de resistencia, daño y velocidad hasta un límite. Eventos con umbral de recogida y acciones configurables. Teclado, mando y pantalla táctil con distribución editable. Música y efectos sintetizados, tempo, volumen, asignación e importación de audio compatible. |
| Pruebas | Simulación aislada, vista táctil, inicio desde el área y el centro de vista 2D, estadísticas y registro de eventos. La instalación Android se verifica por separado. |
| Asistente | llama.cpp local bajo demanda. Catálogo con archivos GGUF, importación local o URL HTTPS con hash. Selección automática inicial o ajuste manual de capas. Contexto seleccionado, registros por modalidad, esquemas de operaciones, planes breves sobre plantillas, confirmación, memoria, deshacer y cancelación. No se envían proyectos a un servicio de inferencia externo. |
| Mundo 3D | Se conserva la planta sincronizada con perspectiva, instancias de GLB, importación glTF con dependencias locales, catálogo KayKit, Bosque, físicas, combate, audio y animación. La preparación de personajes inspecciona huesos, pesos y clips, aplica altura y perfil de protagonista, perseguidor o guardián, y comprueba compatibilidad de esqueletos. TripoSR es una descarga opcional independiente. |
| Distribución | Editor portátil de Windows x64 con herramientas administradas. Juegos de Windows, APK de depuración ARM64 y x86-64 y salida Web HTML/WASM. El APK de la demostración se genera abriendo el proyecto NLS y usando el servicio de exportación del editor. Los juegos excluyen pesos, conversaciones y editor. |

## Proyectos de demostración

**Noel Racing — De chatarra a leyenda** utiliza cuatro tramos modulares editables, nueve mallas originales del kit de carretera y siete modelos del catálogo existente. Incluye conducción arcade asistida en curvas, tráfico variable, conos, perros, bonificación de vida, tres saltos por carga, taller de diez categorías y perfil persistente. Los cuatro recorridos se pueden repetir con otra semilla de tráfico. Los mapas representan el trazado y la distancia de la carretera. El punto guardado recupera el avance en reposo y regenera el tráfico.

**Noel Adventure — La fortaleza perdida** tiene un bosque de 4096 × 720 px con 234 instancias y una fortaleza de 4608 × 720 px con 656. Las dos áreas se construyen mediante las fábricas de edición y se pueden modificar. El Rey del eclipse cambia de patrón al perder salud. El proyecto descargable comienza con tres vidas en Normal. La variante de cinco vidas es una prueba de reexportación.

**Bosque abandonado** conserva su fuente .noel. El archivo Bosque.nls transporta los recursos de las dos áreas. En el editor 3D la vista superior representa el mismo mundo en metros. Para hacer plataformas se crea otro proyecto en modalidad 2D.

## Trabajo pendiente e impacto

| Prioridad | Pendiente |
| --- | --- |
| Dispositivos y distribución | Jugar la partida completa en un teléfono ARM64, comprobar acelerómetro y calibración, evaluar giroscopio como entrada adicional, escuchar la mezcla, probar vibración, botones simultáneos, zonas seguras y medir rendimiento. Verificar la GPU objetivo y el flujo completo de instalación de Android en un Windows limpio. Preparar AAB, credenciales de distribución, firma estable, iconos y perfiles avanzados de orientación y arquitecturas. El APK de prueba no está listo para Google Play. |
| Continuidad | Ampliar el historial a múltiples versiones restaurables y asociación opcional en Windows. Las miniaturas son locales. El historial descriptivo viaja en NLS pero deshacer se limita a la sesión. Las capas de dibujo se componen en el atlas guardado. Conservar documentos de dibujo con capas editables queda pendiente. |
| Autoría 2D | Aventura cenital, ocho direcciones, carreras, naves, puzles y RPG requieren controladores y plantillas propios. Faltan trazados editables, conexiones automáticas para otras familias de mosaicos, más superficies, selección y recorte avanzados de dibujo, animación por huesos 2D y generación de movimientos desde fotos. Una imagen fija requiere fotogramas para animarse. |
| Reglas, personajes y sonido | Ampliar la edición del menú a pantallas secundarias, los perfiles autónomos de aliados y animales, el guardado del jugador fuera de carreras, las fases de jefes, el audio por buses, MIDI y SoundFont. Las reglas actuales se limitan a los eventos y acciones registrados. |
| IA y recursos | Faltan búsqueda de repositorios GGUF con varios fragmentos, selección automática comparada entre CUDA y Vulkan, cola general de tareas, cobertura de todas las herramientas y aislamiento de extensiones generadas. El asistente no ejecuta código nuevo. La elección de temas y objetos por el modelo puede requerir correcciones. Ampliar los adaptadores externos con autorización y licencia individual. |
| Laboratorio 3D | TripoSR genera geometría aproximada de una imagen. Faltan eliminación de fondo integrada general, reducción interactiva, rigging y pesos automáticos para una malla estática, edición de articulaciones, retargeting entre jerarquías distintas, humano paramétrico, cuadrúpedos y reconstrucción multivista. No se garantiza la identidad o la geometría oculta. |
| Construcción 3D | Quedan el modelador arquitectónico completo, mapas de altura, esculpido, materiales PBR avanzados, ríos curvos configurables, navegación compleja, edición de jerarquías y niveles de detalle para mundos grandes. |
| Catálogos y experiencia | La biblioteca prioriza material compatible suficiente para las tres muestras. Aún no cubre todas las cantidades y categorías de la especificación inicial. Pendientes la traducción completa al inglés, reorganización libre de paneles y más pruebas de accesibilidad, hardware y escalado. |

Véanse también las [decisiones técnicas](docs/DECISIONES.md) y el [inventario de licencias](THIRD_PARTY_NOTICES.md).
