# Ajedrez LR

En Inicio abre Ajedrez LR / 2D. Elige en Propiedades el color, el rival y el nivel inicial. Guarda con Ctrl+S y pulsa F5. La pantalla de partida permite cambiar el tablero y reiniciar con otro rival. El NLS guarda el diseño inicial. El historial de la partida se conserva en memoria hasta reiniciar o salir.

Selecciona origen y destino. En la última fila elige la promoción. La pantalla admite reclamar tablas en la posición actual por tres repeticiones o 50 movimientos. Cinco repeticiones y 75 movimientos producen tablas automáticas. Se reconocen finales básicos de material insuficiente. No hay árbitro completo para posiciones muertas, reclamación anticipada ni reloj.

En Windows pulsa Instalar Stockfish 18 y luego Nueva partida. La aplicación descarga el ZIP x64 oficial, verifica SHA-256 y extrae el ejecutable al perfil del juego. Fuente y licencia GPLv3 disponibles en https://github.com/official-stockfish/Stockfish/tree/sf_18 . En Linux usa /usr/games/stockfish. El protocolo UCI asigna los niveles 1 a 11 a Skill Level 0 a 20 y solicita 450 ms por búsqueda. El nivel no corresponde a un Elo medido. Web y equipos sin Stockfish usan un rival básico local con distinta probabilidad de elegir una jugada aleatoria.

## Validación

Con Godot 4.7.2 en Linux pasaron chess_rules, chess_preview y chess_project. Ejecutar con godot --headless --fixed-fps 60 --script tests/NOMBRE.gd. Para Stockfish usar godot --headless --script tests/chess_engine.gd -- /ruta/stockfish sin fijar la velocidad de reloj. Con Stockfish 15.1 y e2e4 se midieron 629 ms (incluido inicio), 471 y 461 ms. No son mediciones de Android ni Windows.

## Prueba móvil ARM64

La plantilla de ajedrez incluye Stockfish 18 para Android ARM64. Su origen es https://github.com/official-stockfish/Stockfish/releases/tag/sf_18 . El APK contiene los avisos, la licencia y la referencia al código fuente. El motor se intenta iniciar como proceso UCI local. Si el sistema no permite ejecutarlo, la interfaz indica Motor básico. El emulador x86_64 verifica el arranque con ese rival. En teléfonos ARM64 hace falta comprobar que Stockfish responde tras e2–e4 y que la indicación permanece después de la respuesta.

Automático estima el perfil con memoria física y núcleos. Básico limita a 30 FPS, cuatro fragmentos, 4 MiB de tabla y 250 ms de búsqueda. Equilibrado limita a 45 FPS, ocho fragmentos, 8 MiB y 350 ms. Alto limita a 60 FPS, doce fragmentos, 16 MiB y 450 ms. El límite de tabla no incluye las redes neuronales ni el resto de la aplicación. Se conserva la preferencia en el dispositivo. Para aplicar la memoria de búsqueda, inicia una partida nueva. Estos límites no garantizan los FPS ni el tiempo de respuesta.

Para comparar equipos, registrar modelo, RAM, versión Android, perfil y motor mostrado. Jugar diez minutos, incluyendo capturas y promoción. Comparar el tiempo entre tocar destino y el inicio de respuesta en niveles 1, 6 y 11. Comprobar pausas y temperatura tras varios minutos.
