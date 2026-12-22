# Ajedrez LR

En Inicio abre Ajedrez LR / 2D. Elige en Propiedades el color, el rival y el nivel inicial. Guarda con Ctrl+S y pulsa F5. La pantalla de partida permite cambiar el tablero y reiniciar con otro rival. El NLS guarda el diseño inicial. El historial de la partida se conserva en memoria hasta reiniciar o salir.

Selecciona origen y destino. En la última fila elige la promoción. La pantalla admite reclamar tablas en la posición actual por tres repeticiones o 50 movimientos. Cinco repeticiones y 75 movimientos producen tablas automáticas. Se reconocen finales básicos de material insuficiente. No hay árbitro completo para posiciones muertas, reclamación anticipada ni reloj.

En Windows pulsa Instalar Stockfish 18 y luego Nueva partida. La aplicación descarga el ZIP x64 oficial, verifica SHA-256 y extrae el ejecutable al perfil del juego. Fuente y licencia GPLv3 disponibles en https://github.com/official-stockfish/Stockfish/tree/sf_18 . En Linux usa /usr/games/stockfish. El protocolo UCI asigna los niveles 1 a 11 a Skill Level 0 a 20 y solicita 450 ms por búsqueda. El nivel no corresponde a un Elo medido. Android, Web y equipos sin Stockfish usan un rival básico local con distinta probabilidad de elegir una jugada aleatoria.

## Validación

Con Godot 4.7.2 en Linux pasaron chess_rules, chess_preview y chess_project. Ejecutar con godot --headless --fixed-fps 60 --script tests/NOMBRE.gd. Para Stockfish usar godot --headless --script tests/chess_engine.gd -- /ruta/stockfish sin fijar la velocidad de reloj. Con Stockfish 15.1 y e2e4 se midieron 629 ms (incluido inicio), 471 y 461 ms. No son mediciones de Android ni Windows.
