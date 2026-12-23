# Noel Asset Studio · primera etapa

Rama de integración `feature/noel-asset-studio`. Base de contenido `3a1d1376`, que incluye Ajedrez LR, León y las recetas previas. No requiere una cuenta de IA externa. El nombre «universal» describe el objetivo de largo plazo.

## Primer uso

1. Extrae el editor de Windows completo. Abre un proyecto 3D de prueba. En **Modelos 3D** instala Blender si hace falta. Su instalador comprueba el archivo de Blender 4.5.13 antes de extraerlo.
2. Abre **Noel Asset Studio** desde esa sección o desde **Laboratorio 3D**. Prueba «una tanqueta» en Automático, calidad Borrador y Android básico. Las plantillas reconocen una familia. La descripción por sí sola no edita sus detalles.
3. Pulsa **Generar o reutilizar**. Puedes encolar otro trabajo. El historial sobrevive al cierre de la aplicación. La cola es temporal. Cerrar el proyecto cancela tareas activas.
4. Gira con el botón izquierdo, desplaza con el derecho y usa la rueda. Doble clic para centrar. Elige las vistas de referencia o un clip para comprobarlo. En objetos no actores puedes repetir el clip en partida al incorporarlo.
5. **Incorporar al proyecto** añade la variante seleccionada a Recursos 3D. Arrastra el recurso al escenario. El NLS guarda el GLB seleccionado, no los archivos de edición. Si la licencia figura sin confirmar, comprueba los derechos del material antes de exportar.
6. Para una forma nueva configura primero un GGUF compatible en Asistente IA. En Diseño libre prueba «Una lámpara de lectura, base torneada verde, cuello de tubo curvo y pantalla con bisagra». En un diseño libre guardado escribe la instrucción, selecciona una pieza y pulsa **Cambiar pieza**. El modelo propone un solo reemplazo. Las otras piezas se conservan en la receta, que vuelve a construirse completa.
7. En el modo fotografía instala TripoSR desde Laboratorio 3D. Recomendada una vista nítida con fondo recortado. Se conserva una copia de cada referencia (hasta cinco de 16 MiB). TripoSR reconstruye desde la primera. Extraer color toma la media de píxeles centrales saturados para las superficies compatibles. No hay registro 3D de vistas, visión comparativa ni inferencia de escala real.

## Auditoría de arquitectura

El editor Godot ya incluye tres rutas distintas. `editor/model_studio.gd` limita los parámetros de 14 categorías y de composiciones de hasta 12 partes. `runtime/arsenal.gd` aporta otras 18 recetas. `editor/services.gd` gestiona procesos, revisión de planes y el ingreso de GLB por hash en el proyecto. `ai/inference.gd` mantiene un servidor local temporal llama.cpp. `runtime/library.gd` importa GLB autocontenidos. `laboratory_3d/prepare.py` fija fuentes y hashes de TripoSR y sustituye torchmcubes por scikit-image. El nuevo módulo reutiliza estas fronteras. No obliga a incrustar Blender, pesos ni GGUF en los juegos.

| Proyecto y revisión | Código y dependencias observados | Decisión |
|---|---|---|
| [AnyMachine](https://github.com/apekshik/anymachine/tree/13dfead28a5a09d1d5c80091ece1d0862deee2b7) MIT | PIPELINE.md, stilt/build_stilt.py y verify_glb_motion.py. bpy, bmesh, NumPy, modelos y revisión por etapas. El ejemplo Stilt documenta participación humana. | Pivotes, ciclos y comparación de transformaciones tras la reimportación. Sin copiar sus modelos. |
| [AnyKit](https://github.com/apekshik/anykit/tree/9ab61cac00a5eb3afdd87d5ee989134930c307b8) MIT | agent/kit_builder.py y kit/tools/normalize.py. Claude Agent SDK, fal, Blender, normalización y valoración visual del lote. | Materiales compartidos, perfiles y vistas comparables. Se omite el crítico remoto. |
| [AnyScene](https://github.com/apekshik/anyscene/tree/88c1daf0b47b122359c357eb502cfc1b960609a5) MIT | builder/scene_builder.py, sources.py y SKILL.md. Orquestación de recursos, Claude Code, fal, Cycles y FFmpeg. | Se mantiene la composición de escenas de Noel. No se integra el servicio ni se promete generar ciudades con esta fase. |
| [AnyShot](https://github.com/apekshik/anyshot/tree/21e844ce5960f3c8b0f8f8a1dbfa71b27d3b6ebb) MIT | agent/director.py y camera/camrig.py. Agente remoto, cámaras y render en granja. | Cámara ortográfica por límites del modelo y cinco tomas fijas. Cinemáticas de escena pendientes. |
| [TripoSR](https://github.com/VAST-AI-Research/TripoSR/tree/107cefdc244c39106fa830359024f6a2f1c78871) MIT | tsr/system.py, requirements.txt, PyTorch, Transformers, trimesh, DINO y checkpoint. Aproximadamente 6 GB de VRAM con los valores originales. | Reutilizar el trabajador local instalado. La nueva cadena fotográfica no se probó con pesos reales. |
| [Quaternius](https://quaternius.com/faq) | Es una biblioteca de descarga. Cada paquete indica su licencia. [Caballero](https://quaternius.com/packs/knightcharacter.html) y [zombis](https://quaternius.com/packs/animatedzombie.html) anuncian CC0. | No se incluyeron descargas nuevas. Caballero y variante infectada usan los GLB de KayKit que ya estaban en assets/kit.json. |
| [Blender](https://github.com/blender/blender/blob/main/source/blender/python/intern/bpy.cc) | API bpy, GPL según archivos y COPYING. Importador y exportador glTF, Cycles desde Python. | Proceso aparte con configuración de fábrica y autoejecución desactivada. Los generadores propios para Blender indican GPL-3.0-or-later. |

Las licencias de código no se extrapolan a pesos, datos, fotografías o servicios. Los proyectos de Apekshik sirvieron de referencia metodológica. No se han incorporado sus clientes ni sus servicios de pago.

## Opciones para RTX 3070 Laptop de 8 GB y 16 GB RAM

Valores declarados por los proyectos, no mediciones de la laptop. La VRAM libre real depende también de Windows y la pantalla.

- [Stable Fast 3D](https://github.com/Stability-AI/stable-fast-3d) ronda 6 GB y merece comparación de texturas. Requiere revisar la licencia comunitaria de Stability AI y sus extensiones antes del empaquetado.
- [SPAR3D](https://github.com/Stability-AI/stable-point-aware-3d) declara unos 7 GB en modo de baja memoria, frente a 10,5 por defecto. [TripoSG](https://github.com/VAST-AI-Research/TripoSG) pide al menos 8 GB y utiliza pesos adicionales. Falta margen para recomendarlos como predeterminados.
- [Hunyuan3D 2](https://github.com/Tencent-Hunyuan/Hunyuan3D-2) declara 6 GB para geometría y 16 con textura. Licencia comunitaria específica. [2.1](https://github.com/Tencent-Hunyuan/Hunyuan3D-2.1) sube a 10 GB solo para forma. [TRELLIS.2](https://github.com/microsoft/TRELLIS.2) documenta al menos 24 GB.
- Se mantiene TripoSR. No se comprobó que una alternativa mejore a la vez calidad, tiempo y memoria en Windows. Blender renderiza por CPU con hasta seis hilos. El trabajador de fotos baja la resolución de extracción si detecta menos de 5 GiB libres, lo cual no garantiza que los pesos quepan. El GGUF se descarga al detener su servidor. Cada trabajo ejecuta las fases en serie. El límite temporal es diez minutos por fase. No hay límites duros de RAM o VRAM.

## Índice técnico y fases

| Estado | Ruta | Responsabilidad |
|---|---|---|
| Implementado | editor/asset_plan.gd | Vocabulario español, esquema acotado, curvas, perfiles y juntas. Máximo 24 partes con 14 puntos por trayectoria. |
| Implementado | editor/asset_bank.gd, editor/services.gd | Cola de 12, caché, cancelación, validación, versiones e importación. Solo se publica index.json tras verificar los dos GLB. |
| Implementado | editor/asset_studio.gd, editor/asset_view.gd | Ventana, filtros, previsualización, clips, referencias, perfiles y comparación. |
| Implementado | scripts/noel_assets.py, scripts/noel_model.py | Constructor fijo, copias del generador, escena editable, vistas, dos GLB, informe y comprobaciones. |
| Implementado | ai/catalog.gd, runtime/world.gd | Recuperación de versiones por términos y alias, reproducción opcional de un clip en recursos que no son actores. |
| Experimental | Diseño libre y foto | Un reintento ante un plan inválido. No hay bucle de corrección visual. Prueba pendiente con GGUF y TripoSR reales. |
| Siguiente fase | Entradas y evaluación | Segmentación, múltiples vistas registradas y evaluación local con presupuesto. Comparar reconstrucciones con fotos propias del mismo objeto. |
| Posterior | Juego y optimización | Rig automático, piezas intercambiables, conducción y daños, estados, LOD a distancia y compresión de texturas. Integración en partidas y medición en el Galaxy A25. |

El identificador de caché incluye receta, texto, perfil y hashes de referencias. Una consulta por sinónimos muestra candidatos. No existe un índice vectorial ni se sustituye automáticamente un recurso por otro semánticamente cercano. La cola no se recupera después de un corte. Los directorios incompletos no se consideran versiones. Las carpetas de generación contienen datos privados, incluidos textos y referencias. Se accede desde Abrir carpeta local.

La IA produce datos declarativos. El programa invoca solo el generador instalado y nunca ejecuta el Python de un proyecto o de la caché. Un proceso separado no equivale a una máquina virtual aislada. No se admite código Python arbitrario del modelo. Los materiales procedurales del .blend pueden tener más detalle que el material PBR básico del GLB. Las dos variantes conservan los rigs existentes sin simplificar sus mallas. No se promete un tope exacto de polígonos.

## Pruebas reproducibles

- `godot --headless --script tests/asset_studio.gd -- --generate` prueba dos trabajos secuenciales, caché, geometría, visor, animación en escena, NLS y cancelación. Usa un perfil temporal de pruebas dentro de user://test_assets.
- `python tests/asset_batch.py <directorio-nuevo> --blender <ruta-al-ejecutable>` genera los diez casos. Ejecuta después `godot --headless --script tests/asset_import.gd -- <directorio-nuevo>`. No uses un directorio que contenga otros lotes.
- En Windows con el portátil extraído, `./Test-NoelAssets.ps1 -Studio C:\NoelGameStudioAI` prueba el robot. Usa `-InstallBlender` si falta el complemento. Para probar la foto añade `-InstallTripo -Photo C:\Fotos\objeto.png`. La instalación descarga varios GB. No se requieren servicios comerciales.
- Pruebas locales en Linux con Godot 4.8 y Blender 4.3.2. El entorno avisó que Draco no estaba instalado. Los GLB no dependen de esa compresión. La prueba automatizada en GitHub utiliza Blender 4.5.13 y Godot 4.7.2. No se ha ejecutado en hardware ARM ni se ha evaluado calidad con jueces humanos.

La campaña León y el ajedrez siguen intactos. Los recursos están disponibles para incorporación, no reemplazan las piezas u oponentes automáticamente.

## Estudio adicional de la Catedral de León

Para reproducir la segunda fachada, ejecuta desde la raíz del repositorio en una carpeta de salida vacía

```
blender -b --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/asset_facade.py -- salida_leon
```

Esta interpretación manual se guía por la [fotografía de Adam Jones](https://commons.wikimedia.org/wiki/File:Facade_of_Cathedral_at_Sunset_-_Leon_-_Nicaragua_(31563044745).jpg) (CC BY-SA 2.0). No incluye la fotografía ni emplea sus píxeles como textura. Las dimensiones son ilustrativas. El script específico es necesario para reproducir el estudio. La receta genérica del lote produce una iglesia distinta. Godot 4.8 verificó 53 952 triángulos para PC y 46 210 para Android. Conviene simplificar más antes de repetirlo en escenas móviles.
