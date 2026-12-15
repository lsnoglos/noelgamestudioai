# Componentes de combate 3D · primer incremento

Este incremento no crea todavía un juego multijugador completo. Añade componentes opcionales al controlador 3D a pie; no modifica el controlador de Racing ni habilita LAN para un género que todavía no tiene adaptador.

## Probar desde el editor

Abre una copia de Bosque abandonado (3D). En Cápsulas, instala Primera persona, Armas de energía, Escudo regenerativo y Efectos de disparo. Las dependencias se resuelven automáticamente. Guarda como un NLS nuevo y pulsa Probar.

También puedes pedir al asistente local: «En esta área, activa primera persona con campo de visión de 85 grados, armas de energía con capacidad 24, escudo regenerativo de 100 y efectos de disparo de intensidad 1». La recuperación selectiva del compositor reconoce las cuatro capacidades; el catálogo y la prueba automatizada no equivalen a una nueva inferencia medida.

| Cápsula | Parámetros |
|---|---|
| fps | Campo de visión |
| arsenal | Capacidad, intervalo, recarga, daño de juego |
| shield | Escudo máximo, espera sin impacto, recuperación por segundo |
| pulse_fx | Intensidad visual |

Windows: WASD, ratón para apuntar, clic izquierdo o F para disparar, Espacio, Shift, R para recarga, 1–3 para cambiar de arma, Escape para pausa. Android: controles táctiles, botón Arma y Recarga. Los personajes conservan sus mallas y animaciones originales; la representación local del arma es una construcción procedural original estilizada, compartida entre tres variantes de color/sonido y cadencia.

Efectos: pulso luminoso tridimensional, halo, destello, luz local, partículas de impacto, balanceo y retroceso visual, recarga animada, sonidos sintetizados y señal visual del escudo. La calidad final depende del perfil de renderizado, el escenario y los modelos disponibles. No se afirma equivalencia gráfica con un juego comercial.

## Arquitectura

combat_state.gd mantiene el estado independiente de escena, entrada y renderizado; combat_fx.gd y combat_hud.gd lo presentan. game.gd aplica daño y colisión por raycast en modo individual. Las cápsulas, su validación y la exportación son comunes con el editor. Los modelos originales siguen siendo sustituibles en el flujo de recursos 3D.

tests/combat3d.gd comprueba transacción de cápsulas, esquema de Qwen, recarga, escudo, cámara, daño, sonido y preparación de NLS/exportación. Linux y Windows incluyen esta prueba en sus scripts. Resultados pendientes de Actions.

## Siguiente incremento

Adaptador de combate LAN autoritativo sobre las salas ENet/UDP existentes, sincronización de posición y orientación, disparos y estado de escudo/munición, equipos, reaparición, clasificación y pruebas entre dos procesos y dispositivos reales. Después, escenarios futuristas, modelos de soldados y armas propios, animaciones y acabado visual. No hay bots nuevos, captura de bandera, soldados futuristas completos ni multijugador FPS todavía.
