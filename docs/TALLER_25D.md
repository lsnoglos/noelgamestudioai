# Taller de aventuras 2.5D

## Jugar en Android

Extrae el paquete de prueba **Leon-Ceniza-y-Luz** e instala el APK en un dispositivo compatible ARM64 o x86_64. No necesita cuentas, conexión, GPU NVIDIA ni Blender. Guarda el sector alcanzado en el espacio privado de la aplicación. Al volver tras cerrar la aplicación se reinicia ese sector. No hay guardado de la posición exacta.

Toca para empezar. Mantén D para avanzar, A para volver y J para disparar. El arma apunta al infectado más cercano a su alcance. W salta sobre el ácido. K consume tres unidades para desencadenar una descarga que alcanza a los enemigos cercanos. Si la corredora te sujeta, suelta los controles y toca A, D y J, en ese orden. La batería se recarga sola y las cápsulas la llenan de inmediato. El botiquín devuelve hasta cuatro puntos de resistencia.

Cada sector termina al despejarlo y alcanzar la baliza. La historia da contexto a ese recorrido. Durante esta primera prueba, las provisiones, los supervivientes y el laboratorio se relatan en el diálogo. Las casas y el automóvil son decorativos. No hay exploración de interiores ni rescate independiente. En San Juan cambia la presentación del disparo y la derrota de los infectados se interpreta como curación.

## Editar tu propio juego

1. Abre **Crear aventura 2.5D** en Inicio o usa la plantilla **León · Ceniza y luz**. Guarda una copia con un nombre propio.
2. Pulsa **Área**. Cambia el nombre, panorama, objetivo y diálogo. Pulsa **Nueva área** para intercalar otra escena después de la actual.
3. Selecciona el soldado o un enemigo y cambia sus cuatro piezas. Prueba Reposo, Correr y Atacar. Para dibujar una pieza usa pincel, muestra, borrador o relleno. También puedes importar un PNG transparente propio, hasta 1024 × 1024 y 4 MB. Dibuja de perfil hacia la derecha, con codos y rodillas cerca de la mitad de cada extremidad. Los pivotes son fijos. No se separa automáticamente un dibujo de cuerpo entero.
4. Añade una casa e incrementa los tramos o añade una iglesia y ajusta sus torres. Usa la lista del inspector para seleccionar elementos ocultos tras otros. El color y la escala se aplican al elemento elegido.
5. Arrastra sobre el escenario para desplazar la vista y sobre un elemento para moverlo. Usa la rueda, el mapa inferior y **Encuadrar** para orientarte. Ctrl+D duplica. Supr elimina. Ctrl+Z deshace y Ctrl+Y rehace.
6. Prueba “2 zombis rápidos y 1 casa”. El intérprete reconoce nombres del catálogo, cantidades y algunos calificativos. Separa grupos con “y” o coma. Revisa lo añadido y deshaz si hace falta. No se envía el texto a un servicio externo.
7. F5 inicia una copia de la partida desde el área seleccionada. Esc regresa al taller. Ctrl+S guarda el NLS. Para Android, selecciona la plataforma y pulsa **Exportar**.

## Índice técnico

| Función | Código |
| --- | --- |
| Plantilla y órdenes por texto | editor/tableau_factory.gd |
| Edición del escenario y dibujo | editor/tableau_editor.gd, editor/tableau_paint.gd, editor/pixels.gd |
| Contrato, validación y dimensiones | runtime/tableau.gd, runtime/validate2.gd |
| Dibujo, articulación, cámara, interacción | runtime/playhouse.gd |
| Reglas, enemigos y combate | runtime/lantern_session.gd |
| Archivos y juego independiente | editor/nls.gd, exporters/build.gd, runtime/main.gd |
| Pruebas | tests/tableau.gd, tests/tableau_visual.gd, tests/tableau_delivery.gd, tests/tableau_apk.py, scripts/android-smoke.sh |

El editor y el juego comparten el dibujo y usan una simulación separada. El desplazamiento diferencial del panorama, calle, vegetación y partículas simula profundidad. Las seis vistas son pinturas originales basadas en lugares reconocibles, sin medidas reales. Los generadores ensamblan piezas de ilustraciones ya preparadas. La arquitectura y los controles se apoyan en los conceptos de [articulación por recortes](https://docs.godotengine.org/en/stable/tutorials/animation/cutout_animation.html) y [paralaje](https://docs.godotengine.org/en/stable/tutorials/2d/2d_parallax.html) de Godot.

## Comprobaciones

Ejecuta desde la raíz con un perfil de prueba. Las capturas requieren una pantalla real o virtual y una carpeta existente.

```sh
godot --headless --script tests/tableau.gd
godot --fixed-fps 60 --script tests/tableau_visual.gd -- /ruta/capturas
godot --headless --script tests/tableau_delivery.gd -- /ruta/paquetes Android
python3 tests/tableau_apk.py /ruta/paquetes
```

La simulación automática detiene el avance cerca de los enemigos y resuelve el agarre. Sirve para detectar bloqueos de progresión. Para ajustar la dificultad hacen falta jugadores humanos. El emulador de Android tampoco permite predecir los FPS de un Galaxy A25.
