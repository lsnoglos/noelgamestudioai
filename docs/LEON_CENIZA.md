# León · Ceniza

Prototipo independiente para Noel Game Studio AI. Idea de Noel López. Creación de Noel López y ChatGPT. Los sucesos son ficticios. La cuadrícula es una adaptación de juego con manzanas de 24 unidades, distancias comprimidas y puntos de interacción en la calle. Los edificios funcionan como fachadas. El HEODRA de la historia representa la antigua sede. No sirve para navegación real.

## Probar la campaña

En Inicio abre **León · Ceniza / Jugar demo**. En Android descomprime el artefacto Leon-Ceniza e instala LeonCeniza.apk en ARM64. La partida se guarda al principio de cada misión en el perfil del juego. Desde el menú puedes empezar de nuevo.

- PC usa WASD para andar, ratón para mirar, clic mantenido para disparar y Q para alternar armas. Esc abre la pausa. Para un agarre pulsa la secuencia indicada.
- Android mueve el pulgar izquierdo sobre el control y desliza el derecho para apuntar. Mantén FUEGO y arrastra para ajustar el tiro. Si te atrapan, traza la secuencia sin levantar el dedo.
- En el mapa el norte queda arriba. El trazo dorado indica la ruta, los puntos rojos indican amenazas, el verde marca suministros y el turquesa marca tu posición. La flecha central apunta al objetivo o a un infectado en los combates obligatorios.
- La munición es compartida. Plasma y Electroshot aplican estados breves. El último nivel sustituye las armas por la cura.

| Etapa | Recorrido | Condición |
|---|---|---|
| 1 | Huida y arsenal | Recoge el arma y vence a tres infectados |
| 2 | Casa de suministros | Sigue los puntos de paso y recoge comida |
| 3 | Parque Central, Catedral y HEODRA | Cruza el parque y recoge el botiquín |
| 4 | Mercado y La Unión | Llega hasta los supervivientes |
| 5 | Parqueo y La Recolección | Encuentra la iglesia cerrada |
| 6 | Jardín y Paraninfo de la UNAN | Despeja el acceso y alcanza la puerta en ocho segundos o aparecerá otra oleada |
| 7 | Parque e iglesia de San Juan | Rocía la cura y llega al pulverizador |

## Biblioteca y asistente

En un proyecto 3D, abre Modelos 3D, selecciona un diseño en la biblioteca y genera su GLB con Blender. También puedes importar uno de los 18 archivos de CenizaGLB. Los diseños nuevos son estáticos y CC0. Los personajes animados de la campaña son variantes de KayKit ya presentes en el motor.

En Asistente IA prueba «tanquetas, zombies, comida, soldados y ajedrez» y pulsa **Buscar diseños locales sin gastar tokens**. Elige un resultado y revisa su receta antes de aplicar. La instrucción exacta «Genera con Blender una tanqueta» también permite revisar el modelo sin GGUF. Las descripciones libres siguen el flujo de IA normal. La detección por palabras clave y el catálogo dan sugerencias. La generación libre de campañas desde un párrafo, la modificación de la campaña como NLS y los interiores completos quedan pendientes.

## Índice técnico

| Archivo | Uso |
|---|---|
| runtime/arsenal.gd | Nombres, etiquetas, búsqueda, recetas y coincidencias exactas |
| editor/model_studio.gd y editor/services.gd | Validación y generación de una receta |
| scripts/noel_model.py y scripts/leon_kit.py | Geometría y exportación por lotes en Blender |
| ai/catalog.gd y editor/panels.gd | Consulta de diseños y capacidades |
| runtime/leon_city.gd | Geometría urbana, instancias agrupadas y puntos de destino |
| runtime/leon.gd | Cámara, controles, IA de enemigos, estados y misiones |
| tests/leon.gd | Pruebas, simulación y preparación del APK |
| scripts/alpha.sh | Empaquetado automatizado |

Se probó en Linux con Godot 4.8 y Blender 4.3.2. Ejecuta `godot --headless --fixed-fps 60 --script tests/leon.gd`. La prueba rápida fuerza puntos de paso y verifica reintentos, agarres y oleadas. Una segunda simulación navega por la cuadrícula con puntería ideal y disparo sostenido. No mide dificultad humana ni FPS de teléfono.

## Fuentes y recursos para ampliar

- [KayKit Adventurers](https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0), CC0. Ya integrado en el estudio.
- [Zombis animados](https://quaternius.com/packs/animatedzombie.html) y [caballero animado](https://quaternius.com/packs/knightcharacter.html) de Quaternius, CC0. Referencias externas.
- [Tanques de Newc42](https://newc-42.itch.io/german-low-poly-wwii-tanks), CC0. Referencia externa.
- [FPS de Kenney](https://github.com/KenneyNL/Starter-Kit-FPS) y [ejemplos de Godot](https://github.com/godotengine/godot-demo-projects). Revisar avisos de cada ejemplo antes de reutilizar. No se copió código de estos repositorios.
- Referencias geográficas de [La Unión](https://mapcarta.com/es/W313115475), [La Recolección](https://mapcarta.com/es/W463035123) y [San Juan](https://mapcarta.com/es/W462852047), con información de OpenStreetMap y sus colaboradores. [Fotografía de La Recolección](https://commons.wikimedia.org/wiki/File:Iglesia_la_Recolecci%C3%B3n_-_Le%C3%B3n,_Nicaragua.jpg). No se distribuyen teselas, fotografías ni planos.
