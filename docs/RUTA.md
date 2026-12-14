# Servicios de ruta en el editor

Abre una plantilla de carreras o una copia de [Noel Racing de Alpha 6](https://github.com/lsnoglos/noelgamestudioai/releases/download/v0.2.0-alpha.6/NoelRacing.nls). En **Cápsulas**, escoge una capacidad, pulsa **Instalar con dependencias** y selecciona la instancia en **Instaladas**. Puedes modificarla, duplicarla, reutilizarla en otra área y deshacer con Ctrl+Z. El último valor de cada tipo tiene prioridad. Cada circuito conserva su propia configuración.

| Cápsula | Efecto inicial | Ajuste en el editor |
| --- | --- | --- |
| Turbo | Tres impulsos de 3 s, +54 km/h | Recarga de 18 s, potencia y duración |
| Energía | Una barra alcanza el 90 % de la ruta | Autonomía entre 50 y 200 % |
| Comercio | Compra con el saldo del taller | Seis precios, seis recuperaciones, multiplicador de precios |
| Restaurantes | Tres paradas en la cuarta parte, mitad y tres cuartas partes | Cantidad con separación mínima de 100 m |
| Cinemática | Descenso, caminata y entrada en 4,6 s | Duración de 2 a 10 s |
| Peatones | Descuento de hasta $300 por colisión | Multa y proporción de cruces |
| Partículas de suelo | Salto y aterrizaje según el ambiente | Intensidad entre 0,1 y 2 |

Las siete capacidades son compatibles con áreas que usan el controlador de carreras. La energía sola puede agotar la barra antes de la meta. Para ofrecer comida instala Restaurantes, que resuelve Comercio, Energía, Cinemática y Conducción. En **Eventos** puedes reaccionar a un cruce, una compra, la entrada o el regreso, entre otros sucesos. Fachadas, barra, personas, articulaciones, puerta auxiliar, partículas y sonido procedural usan recursos del motor y código del proyecto. Los vehículos con carrocería fija conservan su malla y reciben un panel móvil superpuesto.

## Cómo conducir

Pulsa **Shift** en PC, **X** en el mando o **Turbo** en la pantalla. Tras el tercer impulso comienza la recarga. El taller acorta esa espera por nivel. La máxima normal suma 8 km/h por nivel de Velocidad a la del vehículo. El nitrógeno tiene su propio indicador, tres saltos y recarga. Salta con **Espacio**, **A** en el mando o **Saltar** en pantalla.

Gana $35 pasando cerca de otro auto sin chocar. Mira los puntos amarillos del minimapa y toca el mapa para ampliarlo. Al aparecer el aviso, mantente a la derecha y **mantén el freno dentro del ensanche amarillo** hasta detenerte. La indicación tiene en cuenta la velocidad y los frenos. Pasar de largo o detenerse en la calzada deja la carrera en marcha.

| Turbo | Entrada a la bahía | Descenso |
| --- | --- | --- |
| ![Turbo](vistas/ruta/turbo.jpg) | ![Frenada](vistas/ruta/bahia.jpg) | ![Conductor](vistas/ruta/bajar.jpg) |

| Camino al restaurante | Compra en la barra |
| --- | --- |
| ![Caminata](vistas/ruta/entrada.jpg) | ![Menú](vistas/ruta/menu.jpg) |

Las capturas salen del juego en Godot Compatibility con un estado de prueba controlado. Durante la visita se detienen la carrera, el tráfico y los temporizadores de poderes. Elige una comida con los botones o las teclas **1 a 6**. La energía nunca supera el 100 %. Con **Salir sin comprar**, **Esc** o el botón **B** del mando vuelves a la misma posición. La parada ya visitada queda bloqueada. El agotamiento termina la partida incluso si quedan vidas. El juego avisa antes de los cruces y descuenta como máximo el saldo disponible, una vez por peatón.

## Prueba con el asistente local

[Descargar el NLS que editó Qwen](https://raw.githubusercontent.com/lsnoglos/noelgamestudioai/main/docs/pruebas/NoelRacing-Ruta-Qwen3.nls) · [Solicitudes, JSON, consumo y operaciones](pruebas/ruta.json)

Se abrió una copia del NLS publicado de Alpha 6 con la aplicación y se confirmó cada propuesta mediante sus servicios. Qwen3 8B Q4_K_M se ejecutó en Linux x86-64, CPU con seis hilos, llama.cpp b13171, contexto 4096 y temperatura 0. Los campos de cada solicitud se recuperan del catálogo y una gramática restringe las respuestas. El modelo elige identificadores o valores. El registro valida las operaciones en una copia y resuelve dependencias. No se ejecuta código generado por el modelo.

1. «En todos los circuitos incorpora turbo, energía del conductor, restaurantes con comercio de alimentos y cinemática, peatones y polvo al saltar.»
2. «En todos los circuitos cambia el precio del agua a 12 dólares y la pizza a 80 dólares, la multa por peatones a 350 dólares, la autonomía de energía a 85 por ciento y la recarga del turbo a 14 segundos.»

| Solicitud | Entrada | Salida | Operaciones confirmadas |
| --- | ---: | ---: | --- |
| Incorporación | 132 | 35 | Una route.install con siete identificadores |
| Ajustes | 183 | 51 | Cinco route.set en los cuatro circuitos |
| Total | 315 | 86 | 401 tokens según el servidor |

La primera comprobación comparaba dos listas con tipos numéricos distintos tras leer JSON. Se corrigió el verificador y se usó el archivo ya creado sin volver a pedir la primera operación. Se comprobaron las cuatro áreas tras cada reapertura y se exportó la variante final a Web desde el editor. El APK y el proyecto de la distribución general conservan los precios y la autonomía iniciales. El ZIP portátil no incluye pesos. Esta prueba no midió Qwen2.5 ni ejecución en GPU.

Para repetir las dos instrucciones con recursos locales verificados y un directorio de salida vacío, ejecuta lo siguiente desde el repositorio.

```sh
godot --headless --script tests/route_local.gd -- "$LLAMA_SERVER" "$GGUF" "$NLS_ALPHA6" "$SALIDA"
```

Para comprobar la edición guardada y exportarla sin repetir la inferencia, basta con la plantilla Web sin hilos de Godot 4.7.2.

```sh
godot --headless --script tests/route_local.gd -- export "$PWD/docs/pruebas/NoelRacing-Ruta-Qwen3.nls" "$SALIDA"
```
