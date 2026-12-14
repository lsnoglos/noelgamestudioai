# Decisiones e investigación técnica

## Mantener un motor común

Se conserva [Godot](https://github.com/godotengine/godot) 4.7.2 para la interfaz, colisión, animación, audio, renderizado y exportación. El código 2D dibuja regiones de atlas con CanvasItem y Camera2D, usa CharacterBody2D para el jugador y cuerpos físicos para sólidos, puertas y plataformas móviles. Los objetos de contacto tienen pruebas de solapamiento y los rivales usan rutinas parametrizadas. La interfaz de edición y la partida leen el mismo documento. Las plantillas y el constructor de la demostración permanecen en el editor.

Los [ejemplos oficiales](https://github.com/godotengine/godot-demo-projects) y [GDevelop](https://github.com/4ian/GDevelop) se revisaron como referencias. Los componentes de lienzo propios evitan añadir la aplicación completa de [Pixelorama](https://github.com/Orama-Interactive/Pixelorama) (MIT) o integrar [LibreSprite](https://github.com/LibreSprite/LibreSprite) (GPL-2.0). Para esta versión se conserva el sintetizador local PCM. [FluidSynth](https://github.com/FluidSynth/fluidsynth) (LGPL-2.1) y los bancos SoundFont requieren gestión de binarios y licencias adicionales. Ningún recurso de OpenGameArt se ha incorporado sin ficha individual.

## Personajes y reconstrucción

Se usa [TripoSR](https://github.com/VAST-AI-Research/TripoSR) en un proceso bajo demanda. La prueba Windows reconstruye una foto con pesos verificados y CPU. La preparación manual actual requiere una silueta limpia. Las superficies ocultas son estimaciones. [Stable Fast 3D](https://github.com/Stability-AI/stable-fast-3d) implica revisar sus condiciones de pesos. [SiTH](https://github.com/SiTH-Diffusion/SiTH) documenta Ubuntu 22.04, CUDA 12.1 y RTX 3090 en su prueba y requiere SMPL-X. No se han distribuido estos modelos.

| Candidato de rigging | Evaluación de integración |
| --- | --- |
| [UniRig](https://github.com/VAST-AI-Research/UniRig) | El autor indica al menos 8 GB de VRAM para generación, sin margen demostrado para el editor en el equipo objetivo. Hay dependencias CUDA adicionales. |
| [SkinTokens](https://github.com/VAST-AI-Research/SkinTokens) | Código MIT, [pesos](https://huggingface.co/VAST-AI/SkinTokens) publicados por separado y CUDA Toolkit 12.1 o posterior en su implementación original. Falta medir un flujo GLB real en Windows y el consumo máximo. |
| [skin-tokens.cpp](https://github.com/localai-org/skin-tokens.cpp) | Apache-2.0, CPU y Vulkan. Candidato para un proceso separado. Las instrucciones revisadas se centran en Linux. Falta verificar conversión, pesos, distribución y resultados en Windows. |
| [skintokens](https://github.com/chris-straka/skintokens) | MIT, Rust y Candle. Ofrece rutas Metal, CPU y CUDA. Pendiente de prueba con los GLB de ambas bibliotecas. |
| [Make-It-Animatable](https://github.com/jasongzy/Make-It-Animatable) | El código tiene licencia MIT. Faltan pruebas de memoria de inferencia y redistribución de todas las dependencias y modelos. |

La alternativa actual comprueba un esqueleto existente, sus índices de articulación, pesos y clips. Solo se copia el perfil de estados si coinciden nombres, jerarquía, bases en reposo y clips del modelo de destino. Esto no transfiere curvas entre esqueletos diferentes. [MakeHuman](https://github.com/makehumancommunity/makehuman) y [3d-gen-TU](https://github.com/TuriaArt/3d-gen-TU) requieren revisar por separado cada malla, textura, accesorio y objetivo de deformación. No se han importado sus catálogos.

## Terrenos y arquitectura

[Terrain3D](https://github.com/TokisanGames/Terrain3D) requeriría validar la extensión y sus binarios para todas las plataformas. [Sculta](https://github.com/wrong-nebula/sculta) y [Meshroom](https://github.com/alicevision/Meshroom) se evaluaron para modelado y reconstrucción de varias vistas. No se han empaquetado estas aplicaciones. Se conserva el generador 3D actual con agua, camino y colisiones.

## Procesos, permisos y distribución

La aplicación usa un único proceso llama.cpp local con puerto efímero y token temporal. Los modelos compatibles se declaran en el catálogo. El asistente entrega propuestas de operaciones con parámetros tipados y requiere confirmación en la aplicación. La edición manual y el juego no requieren un modelo cargado. El proceso de laboratorio y el de inferencia son excluyentes. La prueba automática sustituye la pulsación humana de confirmar por la llamada al mismo método del editor tras validar la propuesta.

Los exportadores parten de una lista explícita de módulos de ejecución. El APK usa firma local de prueba. La canalización publica una versión preliminar únicamente después de la instalación en emulador y la apertura en Windows. Las sucesivas compilaciones en agentes efímeros pueden tener claves de prueba distintas.

## Perfiles 3D y recursos de entorno

Revisamos la [matriz de renderizadores de Godot](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) y sus [ajustes de entorno](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html). El editor portátil, 2D y Web usan Compatibility. Los perfiles avanzados solicitan Forward+ en escritorio y Mobile en Android. Se consulta el método efectivo antes de activar SSR, SSAO o SDFGI. En otros dispositivos se usan el cielo reflejado, sombras y oclusión del material. El costo de la lluvia y la distancia visible dependen del perfil. Medir en el equipo de destino antes de elevar el perfil.

[Terrain3D](https://github.com/TokisanGames/Terrain3D) es MIT, usa GDExtension y mantiene soporte web experimental. [Godot Road Generator](https://github.com/TheDuckCow/godot-road-generator) es MIT y se orienta a la edición de redes en Godot. Mantenemos los tramos paramétricos que ya comparten editor y juego para conservar las curvas, colisiones y los tres destinos sin extensiones nativas. [ambientCG](https://docs.ambientcg.com/license/) permite mapas CC0 importables por canal. Elegimos dos panoramas CC0 de [Poly Haven](https://polyhaven.com/license) y superficies procedurales para contener el tamaño del APK y evitar consultas de red al jugar.

## Blender como herramienta opcional

Validamos la [interfaz en segundo plano](https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html) y la exportación glTF en Blender 4.3.2. En el portátil se instala 4.5.13 LTS desde el ZIP oficial fijado por SHA-256. Se usa un programa local fijo, escena vacía, autoejecución deshabilitada y solo seis valores acotados. El modelo no puede indicar el ejecutable, las rutas o el script. El GLB debe pasar la misma validación que una importación manual. Para regenerar el catálogo desde la raíz ejecuta `blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/noel_model.py -- --kit assets`. El resultado binario depende de la versión del exportador. El nivel de detalle se decide al generar la geometría.

## Generadores y coste de dibujado

La revisión fue de documentación y licencias. Solo se incorporaron los recursos y herramientas declarados en THIRD_PARTY_NOTICES.md.

| Opción revisada | Compatibilidad y licencia | Decisión |
| --- | --- | --- |
| [Building Tools](https://github.com/ranjian0/building_tools) | Complemento MIT que declara compatibilidad con Blender 4.0 | Para las fachadas bastaban plantas repetibles, balcones y huecos con dimensiones acotadas. Mantuvimos un solo generador y se probó en 4.3.2 y 4.5.13. |
| [CarGen](https://github.com/fpagerie/cargen) | GPL-3.0, documentación para Blender 2.8 y posteriores | No se incorporó el complemento ni sus preajustes. Las dos carrocerías originales conservan la separación entre pintura, ruedas, luces, cristales y accesorios que necesita el taller. |
| [Infinigen](https://github.com/princeton-vl/infinigen) | BSD-3-Clause. Su [matriz de instalación](https://github.com/princeton-vl/infinigen/blob/main/docs/source/Installation.md) califica de experimental la instalación mínima nativa para Windows y excluye allí el terreno CPU y CUDA. | Para el portátil se usaron árboles, cumbres y colinas exportables como GLB sin instalar un segundo entorno de generación. |
| [MultiMesh de Godot](https://docs.godotengine.org/en/stable/classes/class_multimesh.html) | Integrado en el motor MIT. Las instancias se agrupan para dibujar y comparten el recorte de visibilidad. | El juego mueve una ventana de pista, limita las copias y agrupa solo variantes estáticas compatibles. Ver mediciones en COMPARATIVA.md. |
