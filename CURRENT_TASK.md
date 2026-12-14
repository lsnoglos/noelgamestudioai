# Carreras LAN desde Alpha 7

Rama feature/local-lan creada desde 5d69af3. Godot 4.7.2, NLS 1.

1. Transporte ENet, anuncios UDP, versión, sala, IP manual, controles y desconexión en runtime/lan.gd. Prueba lan_room con dos instancias y un intento incompatible.
2. Política compartida por Multijugador y lan.configure. Qwen3 8B activó la red en el NLS público de Alpha 7. Guardado, deshacer y reapertura verificados. Intento válido de 126 + 28 tokens. Se corrigió la validación de enteros después de un primer rechazo de igual consumo.
3. Simulación autoritativa y mensajes acotados en race_field y race_wire. Pasaron 21 comprobaciones de cuatro jugadores, más drive (33) y journey (24). Sala, taller y HUD conectados. Se validaron 12 controles de sala con cuatro participantes y 22 comprobaciones de carrera con dos procesos de Godot. El invitado utilizó la plantilla nueva y el anfitrión abrió la copia de Qwen. Se exportó esta última a Windows desde Linux.
4. Consolidar permisos y exportación, ejecutar la regresión y publicar en GitHub Actions.
