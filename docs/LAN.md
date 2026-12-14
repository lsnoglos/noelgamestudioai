# Multijugador LAN · Noel Racing

## Jugar
1. Instala la misma versión del juego en 2 a 4 equipos Windows o Android y conéctalos a la misma red local de confianza. No se requiere Internet ni servidor externo.
2. En el menú, elige **Multijugador LAN**, escribe un nombre distinto y pulsa **Crear sala** en un equipo.
3. En los demás, selecciona la sala detectada o escribe la IPv4 local que muestra el anfitrión. Usa UDP 31878 para la partida y UDP 31879 para el descubrimiento. No abras estos puertos hacia Internet. Si la red aísla clientes o bloquea anuncios, prueba una red privada que permita la comunicación entre equipos.
4. El anfitrión selecciona el circuito; cada piloto puede visitar el taller antes de marcar **Listo**. Cuando todos estén listos, el anfitrión inicia.
5. Conserva los controles individuales, los restaurantes, el Turbo, el nitrógeno y la energía. Cada piloto tiene su saldo y mejoras de la sala, con $120 iniciales, independientes de su partida individual. La carrera continúa para los demás durante una visita. La clasificación muestra posiciones y abandonos.
6. Si el anfitrión sale, termina la sesión; no hay migración de anfitrión. El modo individual permanece disponible. Web conserva solo ese modo.

## Editar y reutilizar
Abre Noel Racing en el editor, elige **Multijugador**, activa LAN, selecciona de 2 a 4 pilotos y habilita o deshabilita el descubrimiento. Guarda una copia NLS. La política se conserva en el proyecto, no los nombres, direcciones ni sesiones. Los proyectos antiguos sin la política siguen en modo individual.

La operación validada `lan.configure` comparte configuración con el panel. Ejemplo: «Activa el multijugador LAN en Noel Racing para un máximo de cuatro jugadores con descubrimiento automático de partidas». Qwen3 8B eligió la configuración en 126 tokens de entrada y 28 de salida. Hubo un primer intento rechazado por tipo numérico; consumo total 308 tokens. Consulta [registro](pruebas/lan.json) y [NLS de prueba](pruebas/NoelRacing-LAN-Qwen3.nls).

La capa de salas ENet/UDP es independiente de Racing. El adaptador de carreras ejecuta la simulación en el anfitrión y sincroniza estados acotados. Otros géneros requieren su propio adaptador; esta entrega no promete multijugador universal.

## Verificación
La consolidación incorpora `tests/lan_field.gd`, `tests/lan_room.gd`, `tests/lan_export.gd` y `tests/lan_pair.py` al flujo de distribución, comprueba el manifiesto Android y abre una sala en el APK instalado en el emulador API 33 antes de probar la carrera individual. La prueba de dos procesos utiliza loopback; no equivale a dos teléfonos físicos por Wi-Fi. Consulta [Actions](https://github.com/lsnoglos/noelgamestudioai/actions) para el resultado del commit integrado.

[Menú de red](vistas/lan/red.jpg) · [Carrera](vistas/lan/carrera.jpg) · [Clasificación](vistas/lan/tabla.jpg)
