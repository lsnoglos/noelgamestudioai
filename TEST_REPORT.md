# Pruebas de evolución gráfica · 14 de diciembre de 2026

En Linux x86-64, Godot 4.7.2 ejecutó los 19 programas de scripts/alpha.sh con 264 comprobaciones PASS individuales. Las rutas de Adventure y Bosque acabaron con 2080 y 650 puntos. La simulación de carreras recorrió 446,4 km en 7236,3 segundos simulados y completó las mejoras. Las pruebas nuevas cubrieron cápsulas (29), perfiles y PBR (11), modelos (12), generación urbana (6), guía (9) y composición (6). El PCK local abrió los tres proyectos. Se compararon ambos APK de la prueba de edición con sus proyectos, incluyendo clásico a 126 km/h, deportivo a 159 km/h y desplazamiento de la fachada de −16 a −19 m. Se verificaron las firmas y ambas arquitecturas.

Además se probó Blender 4.3.2 desde el servicio de edición y la recuperación de un GLB generado. El exportador gLTF avisó que Draco no estaba instalado. Los GLB se generaron sin esa compresión. Qwen3 eligió la plantilla Racing y el deportivo desde Inicio con 251 tokens de entrada y 60 de salida. La prueba de modificación con los dos modelos, sus consumos y archivos están en [Qwen](docs/QWEN.md). Ver [mediciones y capturas](docs/COMPARATIVA.md).

No hay mediciones en RTX 3070, teléfono físico ni instalación del ZIP de Blender para Windows. La vista de Compatibility usa reflejos del entorno y aproximaciones de luz en charcos. Las capturas de Mesa notifican texturas pendientes al salir. Los resultados de plataforma y la descarga requieren validación en la publicación.

---

## Entrega anterior · Noel Racing

14 de diciembre de 2026. En Linux con Godot 4.7.2 pasaron los 13 programas de prueba de la compilación. Los que imprimen comprobaciones individuales registraron 188 resultados PASS. Los recorridos de Adventure y Bosque terminaron con 2080 y 650 puntos. La conducción automatizada completó 446,4 km en 7236,3 segundos simulados. Se compararon los dos APK de carreras con sus NLS mediante apksigner, aapt y lectura de los campos y recursos. Las pruebas de inferencia real con Qwen3 8B y Qwen2.5 Coder 7B en CPU validaron Costa, cuatro cedros, Cometa GT, precio del taller, reapertura y deshacer.

La publicación requiere los resultados finales de las tres plataformas y la comprobación posterior de los archivos descargados. Las pruebas físicas de sensores, vibración y rendimiento en ARM64 y RTX 3070 siguen pendientes.

---

# Informe anterior · 0.2.0-alpha.2

13 de diciembre de 2026, hora de Nicaragua. [Versión publicada](https://github.com/lsnoglos/noelgamestudioai/releases/tag/v0.2.0-alpha.2) compilada a partir de [730a542](https://github.com/lsnoglos/noelgamestudioai/commit/730a54259de3ac34f11e10fb694539d30fe32fc6) con Godot 4.7.2. Las pruebas de navegador y la comprobación posterior a la descarga se añadieron después de empaquetar. El código de ejecución del juego es el mismo.

## Resultados de compilación y ejecución

| Entorno | Resultado observado | Evidencia |
| --- | --- | --- |
| Linux x86-64 y Windows 2022 | 43 comprobaciones de studio2 y 46 de acceptance con cero fallos. Incluyen verificaciones de apertura de paneles. El recuento no equivale a la totalidad de requisitos. | [Windows](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49152831536) y [compilación](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49152831580) |
| Windows portátil | Se extrajo el ZIP de la compilación y se ejecutó NoelGameStudioAI.exe en modo sin ventana con cada NLS. Ambos emitieron el mensaje de apertura correcto. | [Trabajo windows](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49152831580) |
| Windows, juegos independientes | Se exportaron ambos proyectos y se iniciaron los EXE en modo sin ventana. Se registraron 469 instancias en El vado y 234 en Bosque de la aventura. | [Prueba Windows](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49152831536) |
| Android, Noel Adventure | APK de 57 489 717 bytes, paquete org.noel.adventure, firmas de prueba v2 y v3, bibliotecas arm64-v8a y x86_64. ADB instaló el mismo APK que se publicó en el emulador x86-64 API 33. Se detectó el botón en la captura de 1280 × 720. Al tocarlo inició el bosque en Normal. El juego registró desplazamiento táctil y salto. | [Compilación, instalación y publicación](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49152831580) |
| Android, Bosque | Se exportó desde el NLS migrado, se comprobó la firma y se instaló en emulador API 33. Se abrió el menú y se inició El vado en Normal. | [Prueba Android 3D](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49152831585) |
| Web | Se generaron HTML, WASM y PCK para los dos NLS. El Chromium local carecía del binario. Se repitió en Chrome en Ubuntu con WebGL y se hizo clic en Nueva partida. Se observaron el bosque 2D y El vado 3D en ejecución. | [Prueba Web y artefacto Juegos-Web](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49153233021) |
| TripoSR en Windows | El proceso opcional reconstruyó la muestra captured.jpeg con CPU a resolución 64. Produjo reconstruction.glb con 6382 vértices y 12 762 caras. Esta ejecución terminó correctamente. No se cuenta la anterior cancelada. | [Reconstrucción en Windows](https://github.com/lsnoglos/noelgamestudioai/actions/runs/49149309606) |

## Edición y partida

- **Proyectos y recuperación.** Se creó y reabrió un proyecto 2D de 12 000 px de ancho y un proyecto 3D vacío. Se migró una copia de Bosque.noel. Se comprobó el rechazo de una ruta relativa que salía del contenedor, la conservación de la sesión anterior, respaldo .bak, recursos del autoguardado, cámara y recuperación tras corrupción controlada.
- **Mapa y personaje 2D.** Se pintó un rectángulo de seis mosaicos, se añadió una capa 14, se comprobó el parallax y se rechazó un plan con recurso inexistente sin cambiar las vidas. Se tiñó una plantilla de rana, se duplicó un fotograma y se configuró una secuencia. Se guardó en biblioteca, se simuló la entrega al lienzo, se compartió e importó la ficha y se reabrió el NLS con su PNG. En partida el enemigo patrulló con salud 78 y daño 9. Se probaron grupo y portapapeles.
- **Controles y estados.** Se inyectaron tres contactos de pantalla con índices distintos. Hubo desplazamiento, salto y pulso simultáneos. Se comprobaron colisión, música en reproducción, pausa, protección y caducidad, regla de puntuación, reaparición, pérdida de vidas, derrota, reinicio limpio y aislamiento del documento de edición.
- **Recorrido 2D.** En tests/route2.gd se simularon acciones de desplazamiento, pulso y salto con física a 60 pasos por segundo. El recorrido cruzó las dos áreas, registró ambas fases del jefe y terminó en victoria con 2080 puntos. Continuar cargó el área inicial en ronda 2 con multiplicador mayor que 1. La captura de la fortaleza se preparó por separado para mostrar al jefe.
- **Regresión 3D.** Se verificaron GLB texturizado, instancias compartidas, arrastre en ambas direcciones entre planta y escena, deshacer, terreno, camino, cauce, menú, dificultad, movimiento y animación, salto, controles multitáctiles, persecución, daño, combate, vidas, puntuación, inventario, audio, cancelación y separación de datos. El recorrido de dos áreas terminó con 650 puntos. La conversión glTF local conservó una textura y 76 clips y rechazó referencias externas o remotas. Se descargó y añadió Rogue de KayKit con 6377 caras y 76 animaciones en la prueba local de proveedor.
- **Preparación de personaje 3D.** tests/inspect.gd abrió el NLS, detectó 41 huesos y 3196 vértices con pesos, validó la operación de preparación y comprobó la colisión de 1,9 m y la referencia de caminar. Una roca sin esqueleto produjo un aviso. No se generaron pesos nuevos.
- **Visualización.** Se ejecutó tests/visual2.gd en Linux con Mesa llvmpipe y se inspeccionaron [Inicio](docs/vistas/inicio.png), el [editor 2D](docs/vistas/editor2.png), la [prueba táctil](docs/vistas/juego2.png), la [fortaleza](docs/vistas/fort.png) y [Bosque 3D](docs/vistas/editor3.png). El rendimiento del renderizado por software no es una medición de la RTX 3070.

## IA local y persistencia

Se ejecutó [tests/creative2.gd](tests/creative2.gd) con llama.cpp local y Qwen3 8B Q4_K_M del catálogo en CPU Linux, 6 hilos, contexto 4096, temperatura 0 y límite de 850 tokens. La comprobación automatizada llamó al mismo método de confirmación que el editor.

1. En un proyecto vacío Qwen eligió Bosque y Fortaleza, tres vidas y crecimiento 0,2. Las fábricas del editor aportaron la base de plataformas, movimiento, fondos, controles y audio. El modelo eligió los extras, entre ellos trampas y jefe.
2. En intentos previos hubo tiempos de espera y repeticiones. Se acotó el esquema. Una propuesta válida situó el poder de pulso en el bosque y omitió colocarlo en la fortaleza. La prueba semántica inicial falló. En la ejecución final el ensayo detectó esa omisión y envió una petición adicional al modelo. Se confirmó su nueva operación para colocar el pulso en el área 2 en (1300, 564).
3. Una nueva solicitud produjo cinco vidas, un volador en (3500, 500) y un escudo en (3700, 515), antes del jefe. Se comprobó la nueva escena tras guardar y reabrir el NLS, la memoria de las tres solicitudes y el deshacer en la sesión. El resultado final de la comprobación semántica fue verdadero.

Esta prueba de inferencia se realizó localmente, fuera de Actions. La corrección se pidió explícitamente desde la prueba. No demuestra cumplimiento perfecto en una petición. El juego distribuido es el proyecto editable creado con las fábricas de la plataforma y no el archivo del ensayo de Qwen.

## Edición, reexportación y verificación pública

[tests/deliver.gd](tests/deliver.gd) abrió NoelAdventure.nls en Inicio y usó el servicio de exportación de la aplicación. Reabrió el original, movió la primera moneda de X 310 a 275, añadió un volador, cambió las vidas en Normal de 3 a 5 y sustituyó el sonido premio por cura. Guardó una copia, la reabrió, inició la partida y volvió a exportar. [tests/apk.py](tests/apk.py) verificó ambos APK y los cuatro cambios directamente en sus datos. Cada APK tenía 174 entradas y 45 fichas utilizadas. Se comprobó la ausencia de rutas del editor, IA, modelos, claves, historial y memoria privados. Solo se distribuye la variante original.

Se descargaron los cuatro productos desde [Releases](https://github.com/lsnoglos/noelgamestudioai/releases/tag/v0.2.0-alpha.2) y coincidieron los cuatro SHA-256. Se extrajo el PCK del ZIP y se abrieron los dos NLS descargados en el motor Linux. Se ejecutó [tests/verify_release.py](tests/verify_release.py) sobre las descargas. Coincidieron los niveles, reglas, dificultad, controles, música y demás campos de juego y los 45 recursos usados. La comprobación de hashes es adicional a la verificación de firma con apksigner.

## Lo que falta probar

No se conectó un teléfono físico. El emulador funcionó sin audio y solo se verificó el inicio de la partida y las entradas descritas. Quedan sonido audible, multitáctil físico, recorrido hasta el jefe, victoria, derrota, segunda ronda y rendimiento sostenido en ARM64. También quedan la interacción gráfica completa en Windows de usuario final, la instalación del SDK desde cero en ese equipo, medición de VRAM, CUDA y Vulkan en RTX 3070, Qwen2.5 Coder 7B y pruebas de mando físico. La distribución AAB y el rigging automático están pendientes de implementación.
