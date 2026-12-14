# Noel Game Studio AI

Editor local para Windows x64, en español, con creación independiente 2D y 3D sobre Godot 4.7.2. Versión preliminar de desarrollo.

[Descargas publicadas](https://github.com/lsnoglos/noelgamestudioai/releases) · [Inicio rápido](docs/INICIO.md) · [Pruebas](TEST_REPORT.md) · [Alcance y pendientes](IMPLEMENTATION_STATUS.md) · [Licencias](THIRD_PARTY_NOTICES.md)

## Crear, iluminar y combinar

Elige **Crear videojuego 2D** o **Crear videojuego 3D**. Puedes comenzar en blanco, modificar una plantilla, pulsar **Sorpréndeme** o pedir una propuesta al modelo local. **Cápsulas** combina funciones por área. **Gráficos** reúne perfiles, cielos, reflejos, clima y mapas de materiales. **Modelos 3D** genera recursos con Blender opcional. Los modelos incluidos y las plantillas funcionan sin descargas adicionales.

[Comparar las cinco escenas](docs/COMPARATIVA.md) · [Captura del APK en Android](docs/vistas/a4/android.png) · [Pruebas con Qwen y dos NLS para abrir](docs/QWEN.md) · [Model Studio](docs/vistas/a4/modelos.jpg)

![Graphics Studio con la ciudad](docs/vistas/a4/studio.jpg)

## Noel Racing — De chatarra a leyenda

Abre **Noel Racing / 3D** desde Inicio o carga **NoelRacing.nls**. En **Mundos** puedes cambiar la velocidad del automóvil, la cantidad de tráfico, el precio del taller o el recorrido. Mueve un edificio en la planta o la vista 3D, guarda una copia y pulsa **F5** para conducir. La [guía de inicio](docs/INICIO.md) explica cómo probar los cambios y exportarlos.

| Circuito | Distancia inicial | Entorno |
| --- | ---: | --- |
| Ciudad | 2,4 km | Lluvia nocturna, aceras, luces y pavimento mojado |
| Campo | 2,9 km | Fincas y carretera rural |
| Costa | 3,4 km | Oleaje, orilla y montañas |
| Volcanes | 3,9 km | Laderas de roca y paisaje volcánico |

Elige un circuito y usa A y D para girar, W para acelerar, S para frenar, Espacio para saltar y Esc para pausar. En Android puedes usar los botones o calibrar la inclinación en **Controles**. La conducción sigue las curvas de la ruta y te deja elegir tu posición de lado a lado. Un cruce cercano sin choque suma $35. Un corazón también concede una vida. El nitrógeno lleno permite tres saltos. Los perros cruzan la carretera y una colisión descuenta hasta $150 por gastos veterinarios.

Pulsa **Shift** o **Turbo** para usar uno de tres impulsos. La energía dura el 90 % de la ruta. Gana dinero y frena en una bahía derecha marcada en amarillo. [Conducir, comprar comida y editar las siete cápsulas](docs/RUTA.md) · [Prueba con Qwen3 y 401 tokens](docs/pruebas/ruta.json)

**Multijugador LAN:** crea una sala de 2 a 4 pilotos Windows/Android de la misma red. Configuración y búsqueda desde el editor o Qwen. [Guía LAN](docs/LAN.md) · [Registro de inferencia](docs/pruebas/lan.json).

El taller modifica el rendimiento y el acabado del coche. **Continuar** recupera el último punto guardado. **Circuitos** permite correr de nuevo sin borrar el saldo. El APK funciona por sí solo. Para crear una variante con IA puedes activar un modelo GGUF local, revisar sus propuestas y confirmar los cambios en el editor.

<p align="center"><img src="docs/vistas/ruta/turbo.jpg" width="246" alt="Ciudad bajo la lluvia"> <img src="docs/vistas/ruta/entrada.jpg" width="246" alt="Entrada al restaurante"> <img src="docs/vistas/ruta/menu.jpg" width="246" alt="Menú y barra"></p>

## Descargar y probar

Consulta las [publicaciones](https://github.com/lsnoglos/noelgamestudioai/releases) para los archivos de la versión más reciente. Los enlaces de la tabla siguiente conservan Alpha 7 como referencia anterior.

| Archivo | Uso |
| --- | --- |
| [NoelGameStudioAI-Win64.zip](https://github.com/lsnoglos/noelgamestudioai/releases/download/v0.2.0-alpha.7/NoelGameStudioAI-Win64.zip) | Editor portátil para Windows x64 |
| [NoelRacing.nls](https://github.com/lsnoglos/noelgamestudioai/releases/download/v0.2.0-alpha.7/NoelRacing.nls) | Proyecto editable con cuatro circuitos |
| [NoelRacing-Android.apk](https://github.com/lsnoglos/noelgamestudioai/releases/download/v0.2.0-alpha.7/NoelRacing-Android.apk) | Juego de prueba firmado para ARM64 y x86-64 |
| [SHA256SUMS.txt](https://github.com/lsnoglos/noelgamestudioai/releases/download/v0.2.0-alpha.7/SHA256SUMS.txt) | Sumas para verificar las tres descargas |

En Android descarga el APK desde el navegador, abre Descargas y selecciona el archivo. Si el enlace se abre dentro de otra aplicación y la descarga no comienza, abre la [publicación en GitHub](https://github.com/lsnoglos/noelgamestudioai/releases/tag/v0.2.0-alpha.7) y busca el APK dentro de **Assets**. Es una compilación de depuración. Las claves temporales pueden cambiar entre compilaciones. Respalda tus datos antes de retirar una instalación con firma diferente.

Extrae el ZIP completo, abre **NoelGameStudioAI.exe** y elige una demostración, un NLS existente o un proyecto nuevo. F5 inicia y detiene la prueba. Ctrl+S guarda. Las demostraciones se editan con los mismos paneles, comandos y exportadores que un juego nuevo.

| Proyecto | Cómo probarlo |
| --- | --- |
| Noel Adventure · La fortaleza perdida | Corre, salta y recoge poderes. Abre la puerta con la llave y vence al guardián. Continúa para subir la dificultad. |
| Bosque abandonado | Coloca modelos en el plano o la vista 3D, prueba el recorrido por el puente y la cabaña y reúne los sellos de ambas áreas. |

![Editor 2D con el bosque de Noel Adventure](docs/vistas/editor2.png)

[Inicio](docs/vistas/inicio.png) · [Partida táctil](docs/vistas/juego2.png) · [Fortaleza](docs/vistas/fort.png) · [Editor 3D](docs/vistas/editor3.png)

## Desarrollo

[Guía para agentes](AGENTS.md) · [Formato NLS](docs/NLS.md) · [Decisiones](docs/DECISIONES.md) · [GitHub Actions](https://github.com/lsnoglos/noelgamestudioai/actions)

Con Godot 4.7.2 estable accesible como godot desde la raíz se puede ejecutar el editor sin importar previamente el proyecto. La edición manual funciona sin IA. La distribución extrae el motor, las plantillas y los auxiliares de archivos oficiales verificados.

```sh
godot --path .
for test in studio2 route2 gltf acceptance inspect route canvas progression menus drive journey route_ops stop_scene race_scene race_plan endurance capsules graphics models avenue wizard composition worlds lan_field lan_room lan_export; do
    godot --headless --fixed-fps 60 --script "tests/$test.gd"
done
python3 tests/lan_pair.py "$(command -v godot)"
godot --headless --fixed-fps 60 --script tests/studio2.gd
godot --headless --fixed-fps 60 --script tests/route2.gd
godot --headless --fixed-fps 60 --script tests/acceptance.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --script tests/gltf.gd
godot --headless --fixed-fps 60 --script tests/inspect.gd
python3 scripts/portable.py ../cache ../portable
```

Para repetir la entrega en Ubuntu x86-64 instala Python 3.11 o posterior, pip, unzip, curl, JDK, Platform Tools y Build Tools 36.0.0. Define JAVA_HOME y ANDROID_HOME. Usa carpetas de salida nuevas. La automatización incluye la sonda DXGI de Windows compilada con Zig.

```sh
bash scripts/alpha.sh ../cache ../salida
```

El flujo Noel Studio alpha conserva los tres NLS y los APK de prueba de Adventure y Racing en Actions durante 30 días. Antes de publicar, abre los tres proyectos en el ejecutable Windows, arranca los APK en emulador y comprueba los resultados de Windows, Android y Web del mismo commit. El APK está firmado para depuración y contiene bibliotecas ARM64 y x86-64. La salida AAB y la firma de distribución siguen pendientes.

Para contrastar la descarga con el proyecto fuente coloca los archivos de la misma versión junto con SHA256SUMS.txt en la misma carpeta. El comprobador requiere Python 3.11 o posterior para desarrollo. Para la prueba de IA usa las rutas absolutas de llama-server y del GGUF del catálogo. Las siguientes órdenes son independientes.

```sh
python3 tests/verify_release.py ../descargas
godot --headless --script tests/creative_race.gd -- /ruta/llama-server /ruta/Qwen3-8B-Q4_K_M.gguf /ruta/NoelRacing.nls
godot --headless --script tests/creative2.gd -- /ruta/llama-server /ruta/Qwen3-8B-Q4_K_M.gguf
```
