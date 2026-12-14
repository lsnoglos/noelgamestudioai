# Estado de implementación · etapa 2

Corte del 13 de diciembre de 2026. Versión preliminar 0.2. El objetivo jugable de esta entrega es crear y editar plataformas de desplazamiento lateral y mantener la edición 3D. Consulta [las comprobaciones](TEST_REPORT.md) para distinguir funciones implementadas, pruebas automatizadas y verificaciones pendientes en hardware.

## Qué se puede hacer hoy

| Área | Alcance operativo |
| --- | --- |
| Inicio y proyectos | Inicio sin cargar un juego ni un modelo, alta independiente 2D o 3D, acceso a bibliotecas y configuración, recientes, búsqueda, ordenación, duplicado, retirada de referencias y envío a papelera con confirmación. Guardar, guardar como, Ctrl+S, deshacer, rehacer, área activa, vista, copias y recuperación. |
| NLS 1 | ZIP con documento, manifiesto, versiones, inventario, licencias y recursos deduplicados por hash. Se abre el formato anterior .noel y se guarda una copia NLS. [Contrato y límites](docs/NLS.md). |
| Edición 2D | Proyecto vacío y plantillas de plataformas, bosque y fortaleza. Resolución y área independientes. Arrastre, selección múltiple, desplazamiento, zoom, cuadrícula, pincel, mosaicos, rectángulos, transformaciones, grupos, copia entre áreas, bloqueo y visibilidad. Cámara fija o de seguimiento. Trece capas iniciales, hasta 256 por área, con orden, opacidad, parallax, velocidad y repetición. |
| Biblioteca y personajes 2D | 55 fichas iniciales de atlas y arte propio. Personajes dibujados o importados, recortes por filas y columnas, pincel, borrador, relleno, tintado, espejo, capas de dibujo, duplicado y secuencias de fotogramas, velocidad, vista previa, exportación de hoja PNG, plantillas del proyecto y compartidas en el equipo. El comportamiento se conserva al cambiar la apariencia compatible. |
| Juego 2D | Movimiento con aceleración, carrera, salto variable, margen al salir de plataformas y memoria de pulsación. Sólidos, plataformas móviles, bloques, rebote, trampas, puerta y llave. Monedas, salud, vidas, puntos, bandera, escudo por tiempo o impactos, doble salto, velocidad, vuelo y pulso. Patrulla, salto, vuelo, persecución, ataques a distancia y jefe con dos fases. |
| Partida | Menú, dificultad, HUD, inventario básico, pausa, victoria, derrota, reinicio, transición y ronda siguiente con más enemigos y cambios de resistencia, daño y velocidad hasta un límite. Eventos con umbral de recogida y acciones configurables. Teclado, mando y pantalla táctil con distribución editable. Música y efectos sintetizados, tempo, volumen, asignación e importación de audio compatible. |
| Pruebas | Simulación aislada, vista táctil, inicio desde el área y el centro de vista 2D, estadísticas y registro de eventos. La instalación Android se verifica por separado. |
| Asistente | llama.cpp local bajo demanda. Catálogo con archivos GGUF, importación local o URL HTTPS con hash. Inicio en CPU y ajuste manual de capas. Contexto seleccionado, registros por modalidad, esquemas de operaciones, planes breves sobre plantillas, confirmación, memoria, deshacer y cancelación. No se envían proyectos a un servicio de inferencia externo. |
| Mundo 3D | Se conserva la planta sincronizada con perspectiva, instancias de GLB, importación glTF con dependencias locales, catálogo KayKit, Bosque, físicas, combate, audio y animación. La preparación de personajes inspecciona huesos, pesos y clips, aplica altura y perfil de protagonista, perseguidor o guardián, y comprueba compatibilidad de esqueletos. TripoSR es una descarga opcional independiente. |
| Distribución | Editor portátil de Windows x64 con herramientas administradas. Juegos de Windows, APK de depuración ARM64 y x86-64 y salida Web HTML/WASM. El APK de la demostración se genera abriendo el proyecto NLS y usando el servicio de exportación del editor. Los juegos excluyen pesos, conversaciones y editor. |

## Proyectos de demostración

**Noel Adventure — La fortaleza perdida** tiene un bosque de 4096 × 720 px con 234 instancias y una fortaleza de 4608 × 720 px con 656. Las dos áreas se construyen mediante las fábricas de edición y se pueden modificar. El Rey del eclipse cambia de patrón al perder salud. El proyecto descargable comienza con tres vidas en Normal. La variante de cinco vidas es una prueba de reexportación.

**Bosque abandonado** conserva su fuente .noel. El archivo Bosque.nls transporta los recursos de las dos áreas. En el editor 3D la vista superior representa el mismo mundo en metros. Para hacer plataformas se crea otro proyecto en modalidad 2D.

## Trabajo pendiente e impacto

| Prioridad | Pendiente |
| --- | --- |
| Dispositivos y distribución | Jugar la partida completa en un teléfono ARM64, escuchar la mezcla, probar vibración, botones simultáneos, zonas seguras y medir rendimiento. Verificar la GPU objetivo y el flujo completo de instalación de Android en un Windows limpio. Preparar AAB, credenciales de distribución, firma estable, iconos y perfiles avanzados de orientación y arquitecturas. El APK de prueba no está listo para Google Play. |
| Continuidad | Ampliar el historial a múltiples versiones restaurables y asociación opcional en Windows. Las miniaturas son locales. El historial descriptivo viaja en NLS pero deshacer se limita a la sesión. Las capas de dibujo se componen en el atlas guardado. Conservar documentos de dibujo con capas editables queda pendiente. |
| Autoría 2D | Aventura cenital, ocho direcciones, carreras, naves, puzles y RPG requieren controladores y plantillas propios. Faltan trazados editables, terrenos conectados, más superficies, selección y recorte avanzados de dibujo, animación por huesos 2D y generación de movimientos desde fotos. Una imagen fija requiere fotogramas para animarse. |
| Reglas, personajes y sonido | Ampliar condiciones múltiples, variables, temporizadores y cadenas, editor libre de todas las pantallas, partidas guardadas del jugador, más perfiles y poderes, fases arbitrarias de jefes, misiones ramificadas, audio por buses, MIDI, SoundFont y bibliotecas de mayor tamaño. Las reglas actuales se limitan a los eventos y acciones registrados. |
| IA y recursos | Faltan búsqueda de repositorios GGUF con varios fragmentos, selección automática comparada entre CUDA y Vulkan, cola general de tareas, cobertura de todas las herramientas y aislamiento de extensiones generadas. El asistente no ejecuta código nuevo. La elección de temas y objetos por el modelo puede requerir correcciones. Ampliar los adaptadores externos con autorización y licencia individual. |
| Laboratorio 3D | TripoSR genera geometría aproximada de una imagen. Faltan eliminación de fondo integrada general, reducción interactiva, rigging y pesos automáticos para una malla estática, edición de articulaciones, retargeting entre jerarquías distintas, humano paramétrico, cuadrúpedos y reconstrucción multivista. No se garantiza la identidad o la geometría oculta. |
| Construcción 3D | Quedan el modelador arquitectónico completo, mapas de altura, esculpido, materiales PBR avanzados, ríos curvos configurables, navegación compleja, edición de jerarquías y niveles de detalle para mundos grandes. |
| Catálogos y experiencia | La biblioteca prioriza material compatible suficiente para las dos muestras. Aún no cubre todas las cantidades y categorías de la especificación inicial. Pendientes la traducción completa al inglés, reorganización libre de paneles y más pruebas de accesibilidad, hardware y escalado. |

Véanse también las [decisiones técnicas](docs/DECISIONES.md) y el [inventario de licencias](THIRD_PARTY_NOTICES.md).
