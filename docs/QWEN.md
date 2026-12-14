# Edición local de un circuito con Qwen

El 14 de diciembre de 2026 se abrió NoelRacing.nls, se seleccionó **Campo** (segunda área, 2,9 km, 35 objetos, clásico turquesa) y se envió a cada GGUF la misma petición desde el servicio del editor.

> Convierte este circuito en una ciudad nocturna lluviosa, incorpora reflejos, edificios detallados, tráfico y un automóvil deportivo rojo

[Ver la captura del NLS de Qwen3 reabierto](vistas/a4/qwen.jpg) · [NLS de Qwen3](pruebas/NoelRacing-Qwen3.nls) · [NLS de Qwen2.5 Coder](pruebas/NoelRacing-Qwen25.nls)

Abre una variante y prueba **Campo** para ver la transformación. Se conserva el nombre del área y la forma de la carretera. Los dos archivos proceden del mismo proyecto y comparten el identificador de partida. Los APK de estas variantes son pruebas locales. La versión pública conserva los cuatro ambientes distintos.

| Resultado | Qwen3 8B | Qwen2.5 Coder 7B Instruct |
| --- | ---: | ---: |
| Tokens de entrada | 382 | 378 |
| Tokens generados | 62 | 68 |
| Total informado por llama.cpp | 444 | 446 |
| Evaluación en CPU, sin carga del modelo | 26,56 s | 21,44 s |
| Objetos tras la edición | 91 | 75 |
| capsule.set · city | 14 | 10 |
| capsule.set · rain | 1 | 0,9 |
| capsule.set · reflections | 2 | 1,5 |
| capsule.set · light | medianoche | medianoche |
| capsule.set · traffic | 3 | 2,5 |
| race.vehicle | coupe · 126 km/h | coupe · 126 km/h |
| race.paint | #d91b27 | #d91b27 |

El buscador identifica las familias de herramientas por palabras del pedido y compatibilidad. La gramática reducida solicita solo los campos correspondientes. El modelo elige valores, vehículo, color y franja horaria entre los candidatos. El servicio expande el JSON en siete operaciones. Conducción ya estaba activa, la lluvia resolvió el pavimento mojado y el ambiente sonoro. Se confirmó el cambio, guardó el NLS, reabrió en otro almacenamiento y comprobó deshacer en el editor. Tras exportar ambos NLS a Android se comprobaron firmas v2 y v3, igualdad de áreas, coche, color y ausencia de los procesos del editor. En una primera prueba Coder propuso las 12 del mediodía. Ahora una petición nocturna explícita sin hora usa una selección entre noche, medianoche y madrugada. Los valores anteriores corresponden a la ejecución final.

## Reproducción

Godot 4.7.2 en Linux x86-64, llama.cpp b13171, pesos Q4_K_M del [catálogo con versiones y sumas](../ai/models.json), CPU con seis hilos, contexto 4096, temperatura cero y razonamiento extendido desactivado. Los conteos vienen del objeto usage de la API local. No se enviaron código del juego ni archivos del proyecto al modelo. Los parámetros de muestreo y el hardware pueden cambiar el resultado.

```bash
godot --headless --script scripts/projects.gd -- "$OUT"
godot --headless --script tests/compose_local.gd -- "$SERVER" "$GGUF" "$OUT/NoelRacing.nls" "$OUT/variante.nls"
godot --headless --script scripts/export.gd -- Android "$OUT" "$OUT/variante.nls"
godot --headless --script tests/guide_local.gd -- "$SERVER" "$GGUF"
```

Usa rutas absolutas y un directorio de salida vacío. Repite para cada modelo con un directorio diferente. La última prueba cubre la creación guiada de un juego de carreras desde Inicio.

## Pruebas complementarias en CPU

La guía de Inicio recibió una idea de carreras nocturnas, lluvia, reflejos y un deportivo. En la primera prueba Qwen3 eligió el clásico cuando los actores solo se presentaban como identificadores. Tras indexar las etiquetas visibles de los actores, seleccionó Racing, Cometa GT, 21 h, perfil Equilibrado y los efectos Ciudad, Día y noche, Lluvia y Reflejos. Se creó la base y se verificó el vehículo. Consumo de la segunda ejecución, 251 tokens de entrada y 60 de salida.

También se pidió a Qwen3 una torre azul de ocho plantas, a escala 1 y con detalle alto. Usó 156 tokens de entrada y 51 de salida. Se inspeccionó y aprobó una sola operación `model.generate`. El servicio puso en marcha el script fijo con Blender 4.3.2, importó la torre de 2824 caras en la biblioteca del proyecto y registró la decisión. Estos fueron los parámetros recibidos.

```json
{"kind":"Torre","color":"#0000FF","floors":8,"scale":1,"bend":0,"high":true}
```

![Vista de la segunda pista del NLS de Qwen3](vistas/a4/qwen.jpg)

La captura anterior corresponde al estado antes de comprar las mejoras de chapa y pintura. El automóvil tiene color base rojo y conserva el óxido propio de la progresión inicial del taller.
