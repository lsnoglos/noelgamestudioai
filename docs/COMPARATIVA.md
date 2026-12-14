# Noel Racing · misma cámara, dos versiones

Se ejecutó el juego 3D en Linux, Godot 4.7.2, Compatibility y OpenGL 4.5 con Mesa llvmpipe. Las imágenes de la izquierda provienen de 9ede1a4 y las de la derecha del nuevo generador de circuitos. Se usó el mismo [guion de captura](../tests/compare.gd) en las dos revisiones. Resolución 630 × 1120, distancia 120 m, 28 m/s, ángulo de visión 81,8° en conducción y 68° en el taller. Se igualaron posiciones, tráfico, tiempo de órbita y encuadre. La iluminación y el clima pertenecen al diseño de cada versión. Las imágenes salen directamente del viewport.

| Alpha 3 | Alpha 4 |
| --- | --- |
| ![Ciudad anterior](vistas/a3/ciudad.jpg) | ![Lluvia y luces urbanas](vistas/a4/ciudad.jpg) |
| ![Taller anterior](vistas/a3/taller.jpg) | ![Exposición del clásico](vistas/a4/taller.jpg) |
| ![Costa anterior](vistas/a3/costa.jpg) | ![Agua y cielo HDR](vistas/a4/costa.jpg) |
| ![Campo anterior](vistas/a3/campo.jpg) | ![Fachadas y árboles](vistas/a4/campo.jpg) |
| ![Volcanes anteriores](vistas/a3/volcanes.jpg) | ![Relieve y luz del ocaso](vistas/a4/volcanes.jpg) |

## Mediciones del fotograma capturado

| Entorno | Llamadas de dibujo antes / después | Memoria estática de Godot en MiB antes / después |
| --- | ---: | ---: |
| Ciudad | 97 / 174 | 44,12 / 45,91 |
| Taller | 67 / 87 | 44,72 / 46,67 |
| Costa | 71 / 119 | 43,90 / 45,29 |
| Campo | 91 / 142 | 44,16 / 45,48 |
| Volcanes | 85 / 118 | 44,07 / 45,38 |

La primera implementación urbana con GLB individuales necesitó 431 llamadas y 48,74 MiB. MultiMesh agrupa mallas repetidas sin personalización. Los objetos con tintes, mapas por instancia o animación conservan su escena. Hay más trabajo gráfico que en Alpha 3. Estos contadores describen un fotograma, excluyen la VRAM y no predicen FPS en Android ni en una RTX. El cierre del proceso de capturas con Mesa notificó texturas de OpenGL pendientes en ambas versiones, más en la nueva. Falta aislar este aviso del controlador y medir sesiones largas en equipos físicos.
