# Guía de mantenimiento de Noel Game Studio AI

El objetivo es que una misma persona pueda editar, probar y publicar un juego sin escribir código. Mantén en español la experiencia inicial. Trabaja por incrementos jugables y conserva las tres demostraciones y sus recorridos de prueba. Antes de modificar contratos consulta [NLS](docs/NLS.md), [decisiones](docs/DECISIONES.md), [alcance](IMPLEMENTATION_STATUS.md) y [pruebas](TEST_REPORT.md).

## Ejecución y empaquetado

Usa Godot 4.7.2 estable, GDScript y el renderizador de compatibilidad. Desde la raíz ejecuta `godot --path .`. Para las comprobaciones usa los comandos de README. Las pruebas de GPU, proveedor, TripoSR y GGUF necesitan recursos adicionales. Documenta qué se llegó a ejecutar, con la plataforma y el resultado. Usa perfiles y carpetas de prueba separados de los proyectos del usuario.

- `scripts/pack.gd` construye el PCK del editor. Recorre solo los hijos directos de los directorios permitidos y filtra las extensiones. Actualiza el empaquetador al incorporar módulos anidados o formatos nuevos. Comprueba siempre el PCK empaquetado.
- `scripts/portable.py` verifica las dependencias y reúne el editor, plantillas y herramientas. `engine/hardware.cpp` es la sonda nativa de Windows. `scripts/alpha.sh` incluye su compilación cruzada con Zig. Las descargas y los resultados deben quedar fuera del árbol Git.
- `exporters/build.gd` prepara un proyecto de ejecución independiente para las plataformas. Conserva la lista permitida de código, campos y medios. Para probar usa `tests/deliver.gd`, que abre el NLS y llama al exportador de la aplicación. Verifica ambos APK mediante `tests/apk.py`. Mantén el editor y los procesos de IA fuera del juego.
- Las pruebas de plataforma están en `scripts/smoke-windows.ps1`, `scripts/android-smoke.sh` y `tests/web.py`. El flujo `alpha.yml` puede iniciarse manualmente. En main, cambiar ese flujo o `scripts/alpha.sh` lanza otra compilación y puede publicar una versión preliminar nueva. Los trabajos de compilación solo necesitan lectura. Conserva las versiones publicadas.

## Modelo y edición

- `editor/home.gd` decide entre Inicio, reciente, demostración y proyecto nuevo. `editor/main.gd` coordina documento, navegación, simulador y servicios. `stage.gd` presenta planta y perspectiva del mismo mundo 3D. `canvas2.gd` edita juegos 2D en píxeles.
- `editor/storage.gd` gestiona historial, revisiones y escritura. `editor/nls.gd` define el archivo y el espacio local. Mantén el lector de .noel y prueba la apertura de muestras anteriores. Si cambias el formato, documenta versión, valores predeterminados, migración y rechazo de versiones futuras. Conserva el original al migrar.
- Para una edición duplica el documento en profundidad, modifica la copia, valida y aplica mediante `commit`. Una operación fallida debe conservar el estado previo. Separa identificador de recurso, identificador de instancia y etiqueta visible. La partida recibe datos aislados.
- `editor/platforms.gd` contiene las fábricas reutilizables de áreas, capas, instancias y perfiles. En 2D, para añadir un comportamiento amplía los roles y restricciones en `runtime/validate2.gd`, sus parámetros en `preset`, el inspector, la sesión y la ficha. Añade pruebas de configuración y partida. `runtime/sprites.gd` selecciona recortes y animaciones. `runtime/game2.gd` y `runtime/session2.gd` ejecutan la simulación. Revisa controles, audio y HUD compartidos al cambiar una acción.
- `editor/character2.gd`, `pixels.gd` y `shelf.gd` gestionan fotogramas, atlas y plantillas locales. Para 3D revisa `character3.gd`, `runtime/library.gd`, `runtime/game.gd` y `runtime/world.gd`. Comprueba pesos, huesos y clips antes de declarar animable una malla.
- Las muestras se generan con `scripts/adventure.gd` y `scripts/demo.gd` usando las mismas fábricas. `scripts/projects.gd` crea los NLS. Revisa diferencias de objetos y recursos antes de sustituir una muestra. Evita ramas de ejecución basadas en el título del juego.

## Asistente y recursos

Las herramientas se registran con `register` en `ai/tools.gd` o `ai/tools2.gd`. Declara identificador, descripción, parámetros, modo, dependencias y función. El registro alimenta el contexto y el esquema. Si una herramienta usa la gramática reducida, actualiza también selección, compactación y expansión. Valida tipos, límites y referencias sobre una copia. Prueba casos aceptados, ambiguos y rechazados. No concedas al modelo acceso a procesos, archivos arbitrarios, credenciales ni ejecución de código. Las propuestas requieren revisión. El historial de decisiones pertenece al proyecto y queda fuera del juego.

El catálogo de modelos es `ai/models.json`. Registra revisión, URL, licencia, arquitectura, tamaño, función y SHA-256. Verifica el GGUF y su compatibilidad antes de activarlo. `ai/inference.gd` controla un llama-server en loopback con token temporal. `editor/services.gd` coordina descarga, confirmación, cancelación, exportación y laboratorio. Libera el proceso antes de otra tarea pesada. Para TripoSR conserva los hashes de `laboratory_3d/windows.lock` y la preparación reproducible.

Los proveedores y fichas están en `providers/` y `assets/`. Verifica el permiso de redistribución de cada recurso por separado. Conserva procedencia, licencia, versión y hash en los catálogos y actualiza THIRD_PARTY_NOTICES.md. Trata nombres, metadatos, rutas, URL y archivos como entradas no confiables. Evita rutas externas y scripts en NLS. No subas pesos, claves, cachés, datos de usuario ni ejecutables de prueba.

## Carreras, escena e interfaz

- La entrada de carreras es `editor/racing.gd`. Inicio, Mundos, generación NLS y `ai/racing.gd` llaman a la misma fábrica. Selecciona este controlador por el campo `racing`. Usa `ai/catalog.gd` para búsquedas acotadas y conserva la validación previa a confirmar o deshacer.
- Separa los pasos de simulación de `runtime/drive.gd`, la geometría visible de `runtime/road.gd` y los controles de `runtime/race.gd`. La geometría del tramo se repite. El dinero se abona una sola vez después del cruce completo. Comprueba tanto el perfil de juego como la partida aislada del simulador.
- En 2D separa la proyección del lienzo del parallax de partida. Pincel, relleno y colisión dependen del mosaico. La cuadrícula es una guía. Prueba límites y opacidad con `tests/canvas.gd`. Las reglas y pasos de historia se comprueban en `runtime/progression.gd` y los elementos de menú en `runtime/widgets.gd`.
- Usa las pruebas de README. En Android ejecuta también `tests/race_delivery.gd` y `tests/race_apk.py` para contrastar la variante editada. Revisa los iconos de la captura del emulador, el manifiesto, las dos arquitecturas y el arranque táctil. No publiques si los tres flujos de plataforma no han pasado para el mismo SHA.
