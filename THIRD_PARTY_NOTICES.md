# Inventario de recursos y dependencias

- Godot 4.7.2 estable, MIT. Licencia y avisos completos en `third_party/godot-*.txt`. Se distribuye sin cambios en el paquete de Windows y en los juegos. Motor y plantillas desde el mismo lanzamiento oficial.
- Kay Lousberg, [Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0) y [Skeletons](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0). GLB texturizados con animaciones, CC0 1.0. Fuentes, revisiones y SHA-256 individuales en providers/kaykit.json. Avisos originales en third_party. Las demás mallas iniciales se generan con scripts/art.py y se ofrecen bajo CC0 1.0.
- llama.cpp b13171, MIT, licencia en third_party. Peso opcional de Qwen sujeto a su ficha en Hugging Face, sin incluir en Git. Modelos recomendados Qwen3-8B-GGUF y Qwen2.5-Coder-7B-Instruct-GGUF, Apache-2.0. Verificar modelos adicionales antes de usarlos.
- TripoSR de Tripo AI y Stability AI, MIT (código y pesos). Preparación opcional en laboratorio aislado. Cambios reproducibles en laboratory_3d/prepare.py. Se emplea la configuración de DINO ViT-B/16, sin pesos adicionales de DINO. Los paquetes Python son independientes y conservan sus propias licencias.
- Android SDK, sus herramientas y el JDK no forman parte de los juegos. Su instalación requiere respetar las condiciones de Google y del proveedor del JDK.
- El autor de cada juego responde por sus propias importaciones. El catálogo identifica las autorizaciones declaradas. Verificar atribuciones y derechos antes de distribuir.
