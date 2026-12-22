# Ajedrez 2D: prototipo inicial

Desde Inicio → Ajedrez 2D se abre una partida experimental independiente del editor de proyectos. Permite escoger tablero claro/oscuro, café o verde, jugar entre dos personas en el mismo equipo o contra un rival provisional que elige movimientos de manera simple en segundo plano. Se resaltan los movimientos permitidos; al promocionar se puede elegir reina, torre, alfil o caballo.

El prototipo aún no crea ni exporta un proyecto NLS, no incluye multijugador LAN, Stockfish, niveles, animaciones, guardado ni efectos. No sustituye al ajedrez web anterior. No se ha medido en Android ni se han verificado todas las reglas de tablas; el motor indica las reclamaciones de 50 movimientos y repetición, pero la pantalla todavía no permite reclamarlas. La clave de repetición solo incluye la captura al paso si hay una captura legal disponible; falta ampliar las pruebas de tablas y las reclamaciones.

Pruebas locales: `godot --headless --path . --script tests/chess_rules.gd` y `godot --headless --path . --script tests/chess_preview.gd`. La prueba de reglas verifica, entre otros casos, 8.902 posiciones a tres jugadas desde la posición inicial. Las pruebas actuales no acreditan conformidad total con las reglas oficiales.

La última publicación falló antes de compilar durante la descarga del archivo SHA de Blender 4.5.13 (HTTP 403). El registro no demuestra por sí solo si el rechazo fue temporal o una política del servidor. No se ha alterado la comprobación ni publicado una corrección sin validar su origen.

El flujo alpha fija ahora el SHA-256 del archivo de Blender y lo comprueba después de descargarlo; esta corrección es provisional hasta que GitHub Actions la ejecute. La descarga del archivo de Blender también podría verse afectada por un 403.
