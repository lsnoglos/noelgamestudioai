# Servicios de ruta · base Alpha 6

Rama feature/roadside-capsules desde 7f3af9c, Godot 4.7.2 y NLS 1.

1. Siete contratos nuevos por área y opciones tipadas. Energía por distancia, Turbo de tres usos, estacionamiento y compras con el saldo real, persistencia de los poderes y migración in situ de la segunda mejora. La muestra mantiene el identificador público de guardado de Alpha 6. Pasaron journey (24), drive (33) y capsules (36).
2. Las cuatro áreas ya utilizan las cápsulas. Civiles con aviso, multa única y circulación independiente. Pasaron route_ops (10) y endurance con 125 comidas y 97 victorias en 7262,4 s simulados. Controles, HUD, escapes, partículas, civiles animados, bahías, bar, acciones con reglas y fundido integrados. stop_scene (10) pasó en Godot y se capturaron cinco vistas de la partida con Mesa.
3. Qwen3 8B Q4_K_M en CPU sobre copia NLS Alpha 6, route.install 132+35 tokens y cinco route.set 183+51. Se verificó la reapertura de las dos versiones en las cuatro áreas. La app reabrió la edición de precios y la exportó a Web. Se conserva como docs/pruebas/NoelRacing-Ruta-Qwen3.nls.
Se adjuntan capturas, datos de inferencia y guía en [Servicios de ruta](docs/RUTA.md).

4. Pendiente · regresión consolidada, plataformas y publicación.
