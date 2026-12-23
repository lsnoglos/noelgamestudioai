# Inventario de recursos y dependencias

- Godot 4.7.2 estable, MIT. Licencia y avisos completos en `third_party/godot-*.txt`. Se distribuye sin cambios en el paquete de Windows y en los juegos. Motor y plantillas desde el mismo lanzamiento oficial.
- Kay Lousberg, [Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) y [Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0). GLB texturizados con animaciones, CC0 1.0. Fuentes, revisiones y SHA-256 individuales en providers/kaykit.json. Avisos originales en third_party. Las demás mallas iniciales se generan con scripts/art.py y se ofrecen bajo CC0 1.0.
- llama.cpp b13171, MIT, licencia en third_party. Peso opcional de Qwen sujeto a su ficha en Hugging Face, sin incluir en Git. Modelos recomendados Qwen3-8B-GGUF y Qwen2.5-Coder-7B-Instruct-GGUF, Apache-2.0. Verificar modelos adicionales antes de usarlos.
- TripoSR de Tripo AI y Stability AI, MIT (código y pesos). Preparación opcional en laboratorio aislado. Cambios reproducibles en laboratory_3d/prepare.py. Se emplea la configuración de DINO ViT-B/16, sin pesos adicionales de DINO. Los paquetes Python son independientes y conservan sus propias licencias.
- Android SDK, sus herramientas y el JDK no forman parte de los juegos. Su instalación requiere respetar las condiciones de Google y del proveedor del JDK.
- El autor de cada juego responde por sus propias importaciones. El catálogo identifica las autorizaciones declaradas. Verificar atribuciones y derechos antes de distribuir.
- El portátil incorpora [uv 0.13.15](https://github.com/astral-sh/uv/releases/tag/0.13.15) bajo la opción MIT. Se incluye el aviso en `third_party/uv-license.txt`. La distribución de llama.cpp conserva el aviso de LLVM OpenMP. Los ejecutables proceden de los archivos verificados por `scripts/portable.py`.
- La instalación opcional para exportar APK descarga Temurin JDK 17.0.21.1+2 (GPLv2 con Classpath Exception), herramientas de plataforma Android 37.0.4 y herramientas de compilación 36.0.0. [Términos de Android](https://developer.android.com/studio/terms) y [licencias de Temurin](https://adoptium.net/temurin/). Esos paquetes no se redistribuyen en Git ni en el ZIP del editor.
- [TripoSR](https://github.com/VAST-AI-Research/TripoSR/tree/107cefdc244c39106fa830359024f6a2f1c78871) y [pesos de Stability AI](https://huggingface.co/stabilityai/TripoSR). El trabajador emplea PyTorch, trimesh y scikit-image en vez de la extensión torchmcubes. El entorno administrado se resuelve con hashes en `laboratory_3d/windows.lock`. Conserva las licencias de las dependencias instaladas.
- [Qwen3 8B](https://huggingface.co/Qwen/Qwen3-8B-GGUF), [Qwen2.5 Coder 7B](https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF) y [Qwen2.5 0.5B](https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF). Archivos únicos Q4_K_M, arquitectura qwen3 o qwen2 según el modelo. Las revisiones y hashes se registran en `ai/models.json`. No se redistribuyen los pesos.
- El código de la aplicación no recibe automáticamente la licencia de los recursos o del motor. No se ha fijado una licencia general de publicación del código propio. El titular deberá elegirla antes de autorizar su reutilización por terceros.

## Arte 2D y sonido

- [Kenney, New Platformer Pack 1.1](https://kenney.nl/assets/new-platformer-pack), CC0 1.0. Cuatro atlas originales PNG de 64 y 128 px y fondos, sin el código de otros juegos. Aviso del paquete en [third_party/kenney.txt](third_party/kenney.txt). Copia del paquete obtenida del [espejo de Kenney](https://github.com/bill2432/kenney-2d-mirror/blob/main/packs/new-platformer-pack.zip). SHA-256 del ZIP `553b907f3f0e505ab65f56f245ccaff3123c8fe3f3a0dfce9373b996bfc18cc2`. El generador de catálogo verifica el ZIP y lee los rectángulos del XML.
- Los fotogramas del Rey del eclipse, los planos de cielo, montañas y pinos, el ave y las nubes se generan desde las rutas vectoriales en `scripts/atlas.gd` y `scripts/landscape.gd`. Estos recursos y las melodías procedurales de `runtime/audio.gd` se ofrecen bajo [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Las capturas incluidas muestran la ejecución real de los proyectos.
- Las licencias declaradas por el usuario viajan en las fichas y en el inventario del NLS. Los archivos de terceros pendientes de revisión bloquean la exportación si se utilizan. La aplicación no verifica la titularidad del contenido del usuario.

El atlas original de cielos y vegetación de Noel se genera con scripts/skies.gd. Las ocho fichas se distribuyen bajo CC0-1.0 y comparten el hash de assets/skies.png en assets/skies.json.

Noel Road Kit 1 · nueve mallas originales CC0-1.0 de scripts/roadkit.py, sin dependencias de ejecución. Los identificadores, autores, dimensiones de uso y SHA-256 se consultan en assets/roadkit.json y el generador. No contienen modelos de marcas reales.

### Cielos del editor y los juegos · Poly Haven, CC0 1.0

- [Kloofendal 48d Partly Cloudy (Pure Sky)](https://polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky), Greg Zaal y Jarod Guest. Original HDR 1K SHA-256 `fd94c84997b8a3c353b62c2125a9b44e19509956986a126e472684432a02d798`.
- [Industrial Sunset 02 (Pure Sky)](https://polyhaven.com/a/industrial_sunset_02_puresky), Sergej Majboroda y Jarod Guest. Original HDR 1K SHA-256 `0b92b0a2ea3b2489ec9bb7170960c3a10e5e68567d9a3d9622970fd06caf649f`.

[Licencia de los recursos](https://polyhaven.com/license). Descarga los originales como sky.hdr y dusk.hdr en una carpeta aparte. Ejecuta `godot --headless --script scripts/bake_sky.gd -- /ruta/carpeta` para reducirlos y codificarlos en RGB9_E5 de 512 × 256, conservando los bits en contenedores PNG.

### Model Studio

[Blender](https://www.blender.org/about/license/) es una descarga opcional e independiente en el equipo de edición. La distribución de Windows se verifica contra el [índice oficial 4.5](https://download.blender.org/release/Blender4.5/). El script fuente scripts/noel_model.py se distribuye bajo GPL-3.0-or-later junto con scripts/BLENDER-COPYING.txt. El autor ofrece la geometría y los materiales originales de assets/ng_*.glb bajo CC0-1.0. Recetas y huellas SHA-256 en assets/avenue.json. Ningún juego incluye el intérprete, el generador ni Blender.

### León · Ceniza y luz

Las cuatro láminas retablo*.webp de esta demostración son ilustraciones originales generadas para este proyecto con ChatGPT (OpenAI), sin fotografías ni recursos de juegos de terceros. Las calles, fachadas y distancias son interpretaciones artísticas. Los sonidos proceden del sintetizador del motor. No hay inferencia de imágenes durante la partida.
