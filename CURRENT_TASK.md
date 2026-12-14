# Carreras LAN desde Alpha 7

Rama feature/local-lan creada desde 5d69af3. Godot 4.7.2, NLS 1.

1. Transporte ENet, anuncios UDP, versión, sala, IP manual, controles y desconexión en runtime/lan.gd. Prueba lan_room con dos instancias y un intento incompatible.
2. Política compartida por Multijugador y lan.configure. Qwen3 8B activó la red en el NLS público de Alpha 7. Guardado, deshacer y reapertura verificados. Intento válido de 126 + 28 tokens. Se corrigió la validación de enteros después de un primer rechazo de igual consumo.
3. Pendientes el adaptador de carrera, los controles de sala y las pruebas de juego en red.
4. Consolidar permisos y exportación, ejecutar la regresión y publicar en GitHub Actions.
