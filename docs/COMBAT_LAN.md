# Noel Combat: primer incremento de arena LAN

La demostración Base Omega se abre desde Inicio → Noel Combat / 3D. Es un proyecto editable, no un ejecutable de un juego comercial ni una plantilla que reemplace el motor. Usa los modelos y efectos disponibles en la biblioteca. Los soldados y edificios son provisionales.

## Preparación

1. Abre Noel Combat y guarda el proyecto como NLS.
2. Copia el mismo NLS al segundo PC (o exporta el mismo proyecto para Windows y Android).
3. En Cápsulas verás Arena multijugador y sus dependencias: movimiento, FPS, arsenal, escudo y efectos.
4. Pulsa Probar. En el menú selecciona Multijugador LAN. Escribe un nombre distinto en cada dispositivo.
5. Crea sala en uno y en el otro selecciónala o introduce la IPv4 que muestra el anfitrión. Ambos pulsan Listo y el anfitrión inicia.

Controles: WASD, ratón, clic o F, R, 1/2/3, Espacio, Shift. En Android utiliza los controles táctiles. Escape muestra la tabla de puntuación sin detener la partida. La sesión admite dos a cuatro jugadores y no requiere Internet. UDP 31878 y 31879. No abras estos puertos a Internet.

## Arquitectura

- combat_room.gd deriva de la sala ENet/UDP compartida; amplía solo el canal de controles FPS. Racing conserva su protocolo y adaptador.
- combat_field.gd resuelve movimiento y colisión en el mundo 3D del anfitrión, orientación, disparos por raycast, municiones, escudos, daño, puntuación y reaparición. Los clientes envían controles, no posiciones ni daños.
- combat_lan.gd gestiona sala, interfaz, estado sincronizado y representación local de pulsos. Las posiciones se reciben mediante instantáneas de 20 Hz; aún no hay predicción local ni compensación avanzada de latencia.
- La cápsula arena es configurable: duración 300 s, equipos azul/rojo (o todos contra todos), 15 bajas y reaparición 5 s. El anfitrión decide cuándo termina la ronda. El fuego amigo está desactivado en equipos.
- El modo individual conserva el controlador anterior. No se ejecutan bots, misiones ni coleccionables del modo individual dentro de una partida LAN. La partida no se escribe en el NLS.
- La identidad incluye la geometría de los recursos, transformaciones y cápsulas de cada área; se calculan huellas SHA-256 de los recursos realmente usados. Los dos dispositivos deben usar el mismo proyecto y runtime.
- Windows/Android/Linux nativos conservan LAN al exportar; Web permanece individual. No se afirman pruebas en teléfonos físicos.

## Límites de este incremento

Los puntos de aparición se derivan de la posición inicial del protagonista, con separación para hasta cuatro participantes; conviene dejar libre la zona alrededor de ese punto. El editor aún no tiene un diseñador de puntos de reaparición. Los modelos y armas actuales son provisionales; faltan soldados futuristas, armas de geometrías distintas, escenarios más detallados, radar y efectos adicionales. Las pruebas automáticas incorporadas en tests/combat_lan.gd abren dos mundos y pares ENet aislados, ejercitan movimiento, daño, reaparición, salida, guardado y preparación de exportaciones. Todavía se requiere validar la compilación y jugar con equipos físicos.
