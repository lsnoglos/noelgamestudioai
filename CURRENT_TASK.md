# Trabajo en curso · 14 de diciembre de 2026

Punto de partida 91d92da, posterior a la publicación 0.2.0-alpha.2. Se mantienen Godot 4.7.2, NLS 1 y el exportador de la aplicación. No alterar las versiones ya publicadas.

1. Implementado · separar coordenadas de edición y partida, encuadre, límites, selección y terreno.
2. Implementado en esta alfa · capas, biblioteca, personajes, progresión, reglas, interfaces, controles y configuración local.
3. Implementado · plantilla editable 3D de carreras, registros de IA, pruebas de conducción y reapertura.
4. En curso · pruebas por plataforma y publicación condicionada a resultados reales.

Ver TEST_REPORT.md para la línea de base. Actualizar esta lista en cada incremento.

Linux · canvas 9 comprobaciones, studio2 43 y route2 con victoria, dos fases y ronda siguiente. Los mosaicos usan su tamaño de recurso o las dimensiones del pincel. Se actualizó el rectángulo de la regresión a tres por dos mosaicos de 64 px.

Segundo incremento · capas persistentes, filtros, atlas adicional, reparto, diagnósticos y perfiles Vulkan/CPU. En Linux pasaron canvas (17), studio2 (43) y acceptance (46). Comprobación gráfica con llvmpipe. Próximo bloque · vehículos, pistas y juego. Pendientes reglas, progresión, menús y validación de plataforma.

Tercer incremento · 4 circuitos, 9 GLB originales, generación del kit, validación de datos y simulación reutilizable en drive.gd. tests/drive.gd pasa 32 comprobaciones. A continuación conectar la vista y el taller, registrar acciones, reexportar y verificar.

Cuarto incremento · Noel Racing se abre desde Inicio y permite probar los cuatro circuitos, personalizar la mecánica y exportar con el servicio de la aplicación. Se inspeccionaron las vistas reales de menús, taller y pistas en Mesa. Pasaron 29 comprobaciones en race_scene. La primera comparación NLS/APK detectó redondeo de 1.1099999999999999 a 1.11 en Costa. Se unificó la precisión de salida y se repite la comprobación. Pendientes IA, herramientas generales y publicación.

Quinto incremento · la comparación de ambos APK y proyectos NLS ahora pasa con apksigner v2 y v3, ARM64 y x86_64. tests/creative_race.gd con Qwen3-8B Q4_K_M real en CPU pasó en la repetición con el catálogo corregido. El plan confirmado creó Costa de 3200 m, tráfico 1,6, cuatro cedros, Cometa GT a 165 km/h y precio 90. La reapertura y deshacer funcionaron. Esta variante de prueba se conserva separada del juego original.

Sexto incremento · Historia y Misiones tienen ediciones distintas. Progresión por áreas, objetivos y bifurcaciones, comparaciones, variables, timers y cadenas. Cámara ajustable e inclinación opcional. Linux pasa progression (12), race_scene (29), drive (32), canvas (17) y las regresiones de aventura y bosque. Se amplían las comprobaciones Windows y Web para carreras. Por verificar el paquete de distribución y el emulador.

Séptimo incremento · añadido el arranque táctil del APK de carreras en el emulador API 33, con captura de orientación, inicio de Ciudad y prueba de dirección. La compilación de la versión debe instalar el mismo APK que se publicará.

Octavo incremento · el diseñador añade textos, botones, paneles, fondos, PNG e indicadores a cinco pantallas. tests/menus.gd verifica cinco aspectos de edición, NLS y exportación. El arranque Web llegó a Ciudad, al Bosque de la aventura y a El vado en Chrome. La compilación Windows previa al cambio de menús pasó en Actions.

Noveno incremento · Continuar recupera distancia, vidas, posición y nitrógeno desde la pausa o el último guardado periódico. El tráfico se regenera y el vehículo arranca en reposo. Se escalonan los obstáculos, se añade el sonido de aceleración y se puede seleccionar un servidor CUDA instalado aparte. Pasaron drive (33), race_scene (29), menus (5), studio2 (43) y canvas (17). El emulador anterior pasó en la ejecución 49235968369 de Android. Pendientes la verificación del conjunto final y la publicación.

Décimo incremento · tráfico con desplazamientos variables y parejas en los carriles exteriores a partir del nivel 6. El conductor automatizado de endurance recorrió 446,4 km en 7236,3 segundos simulados a 60 pasos por segundo en 142 intentos. Se corrigieron los iconos ausentes en el emulador, se verificó el permiso de vibración en el manifiesto y se comprobó de nuevo la firma de ambas variantes. En Linux pasaron las 13 pruebas o recorridos del conjunto, incluida la nueva comprobación de mensajes encadenados (progression, 13). El permiso de Android no demuestra la vibración física. Próximo paso · comprobar el paquete y publicar desde Actions.

Preparación del manual · se actualizaron la guía de edición, la referencia del formato NLS y las indicaciones para mantener la plantilla. Se abrieron los proyectos con el PCK local. Los 15 recursos usados de los 16 disponibles en NoelRacing.nls coinciden con los del APK. Las capturas de editor, taller y costa corresponden a la ejecución gráfica de Godot con Mesa.

Compilación candidata · el flujo de publicación requiere que Windows, Android y Web pasen sobre el mismo commit. Comprueba el portable con los tres NLS y arranca en el emulador el APK de carreras que se va a distribuir. El manifiesto SHA-256 cubre el ZIP, el NLS de carreras y su APK. Falta revisar los resultados de la ejecución y descargar de nuevo los archivos públicos para su comprobación final.

Qwen2.5 Coder 7B Instruct Q4_K_M también completó la prueba sobre el NLS local. El servidor verificó 752 tokens de entrada y generó 131. Se confirmó el plan, se verificó la copia reabierta con las cinco operaciones y se deshizo la modificación en el editor.
