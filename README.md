# Noel Game Studio AI

Editor local para Windows x64, en español, con creación independiente 2D y 3D sobre Godot 4.7.2. Versión preliminar de desarrollo.

[Descargas preliminares](https://github.com/lsnoglos/noelgamestudioai/releases) · [Guía de uso](docs/INICIO.md) · [Compilaciones](https://github.com/lsnoglos/noelgamestudioai/actions) · [Licencias](THIRD_PARTY_NOTICES.md)

Extrae el ZIP completo, abre **NoelGameStudioAI.exe** y elige una demostración, un NLS existente o un proyecto nuevo. F5 inicia y detiene la prueba. Ctrl+S guarda. Las demostraciones se editan con los mismos paneles, comandos y exportadores que un juego nuevo.

| Proyecto | Cómo probarlo |
| --- | --- |
| Noel Adventure · La fortaleza perdida | Corre, salta y recoge poderes. Abre la puerta con la llave y vence al guardián. Continúa para subir la dificultad. |
| Bosque abandonado | Coloca modelos en el plano o la vista 3D, prueba el recorrido por el puente y la cabaña y reúne los sellos de ambas áreas. |

## Desarrollo

Con Godot 4.7.2 estable accesible como godot desde la raíz se puede ejecutar el editor sin importar previamente el proyecto. La edición manual funciona sin IA. La distribución extrae el motor, las plantillas y los auxiliares de archivos oficiales verificados.

```sh
godot --path .
godot --headless --fixed-fps 60 --script tests/studio2.gd
godot --headless --fixed-fps 60 --script tests/route2.gd
godot --headless --fixed-fps 60 --script tests/acceptance.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --script tests/gltf.gd
python3 scripts/portable.py ../cache ../portable
```

Para repetir la entrega en Ubuntu x86-64 instala Python 3.11 o posterior, pip, unzip, curl, JDK, Platform Tools y Build Tools 36.0.0. Define JAVA_HOME y ANDROID_HOME. Usa carpetas de salida nuevas. La automatización incluye la sonda DXGI de Windows compilada con Zig.

```sh
bash scripts/alpha.sh ../cache ../salida
```

El flujo Noel Studio alpha conserva los cuatro productos y sus hashes. Comprueba el APK en emulador y abre los dos proyectos en el ejecutable Windows antes de preparar la publicación. El APK está firmado para depuración y contiene bibliotecas ARM64 y x86-64. La salida AAB y la firma de distribución siguen pendientes.
