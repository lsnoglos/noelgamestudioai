# Noel Game Studio AI · Inicio rápido

Descomprime la carpeta completa en una ubicación de Windows x64 en la que tengas permiso de escritura. Abre **NoelGameStudioAI.exe** y conserva a su lado el PCK y la carpeta tools. Para actualizar usa una carpeta nueva. Guarda tus NLS en Documentos.

## Tu primer juego

1. Abre **Noel Adventure** en Inicio. También puedes abrir el NLS o crear un proyecto 2D con la plantilla Plataformas. El proyecto vacío requiere que coloques suelo y un jugador por área.
2. Arrastra un objeto desde la biblioteca inferior. Usa el botón derecho para desplazar, la rueda para ampliar y Mayús para seleccionar varias instancias. En Propiedades cambia su apariencia, tamaño o comportamiento. El pincel y el rectángulo usan el recurso que elijas tras seleccionar la herramienta. La cuadrícula sirve de guía. El tamaño del pincel y del recurso se ajusta por separado. Usa **Ajustar** para ver el área completa y **Centrar** para volver a la selección. Arrastra una esquina con Mayús para mantener la proporción.
3. En **Mundos** cambia las medidas y crea áreas. Una salida con destino cero avanza a la siguiente área o termina el juego. Puedes indicar el número de otra área desde 1. En Capas ajusta orden, visibilidad y parallax. Mantén el factor en 1 en las capas físicas.
4. Abre **Noel Character Studio 2D**. Carga una plantilla o establece columnas y filas antes de importar una imagen. Edita los fotogramas, asigna una secuencia con índices desde 1 y ajusta el comportamiento. Declara tu permiso en el campo de licencia. Guarda en la biblioteca y arrastra la nueva ficha al mapa.
5. Configura vidas y dificultad en Menús, teclas y posiciones táctiles en Controles y las pistas en Audio. Guarda con Ctrl+S. Para importar un proyecto anterior abre su archivo .noel y guarda la copia NLS.

## Probar Noel Racing

1. Elige **Noel Racing / 3D** en Inicio o abre **NoelRacing.nls**. Selecciona Ciudad en la lista superior. En **Mundos** cambia el automóvil y la velocidad máxima. Arrastra un edificio en la planta 2D o en la vista 3D. Cada tramo de decoración vuelve a aparecer a lo largo de la ruta. Guarda una copia antes de experimentar.
2. Pulsa **F5** y abre **Circuitos**. Ciudad, Campo, Costa y Volcanes tienen distinta longitud, tráfico y curvas. Para repetir una carrera conservando tu saldo entra desde Circuitos. **Nueva partida** te pide confirmar el reinicio si ya habías corrido.
3. Usa **A y D** para girar y **S** para frenar. Si desactivas la aceleración automática pulsa **W** o **Gas**. El volante sigue la carretera y tú eliges la trayectoria lateral. Con el mando usa la palanca izquierda, los gatillos y el botón A. En móvil, en **Controles**, activa Inclinación y calibra sujetando el teléfono en tu postura habitual. También puedes usar las flechas.
4. Pasa muy cerca de otro coche sin tocarlo para conseguir $35. El corazón también suma una vida. El nitrógeno se carga en 16 segundos al empezar y permite tres saltos con **Espacio** o **Saltar**. Frena o esquiva al perro para evitar el gasto veterinario de hasta $150. En **Taller** elige las mejoras según tu saldo.
5. Toca el minimapa para ampliar el recorrido. **Esc** abre la pausa y guarda tu avance. Al volver con **Continuar**, se recuperan velocidad, energía, Turbo y saltos del último guardado y el tráfico se vuelve a generar. **Finalizar partida** cierra el recorrido y conserva el taller. Los ensayos en el editor y el juego instalado guardan partidas distintas.
6. Para crear otra pista abre **Mundos**, elige uno de los cuatro ambientes y edita sus parámetros. Con un GGUF activo también puedes pedir «Añade un circuito costero de 3200 metros con tráfico 1.6, cuatro cedros y un Cometa GT de 165 km/h. Activa el taller con precio base de 90». Revisa el plan y confirma. Usa Ctrl+Z si quieres volver atrás.

Con **Shift** o **Turbo** consigues tres impulsos. El coche vuelve gradualmente a su máxima habitual. Las mejoras de Aceleración de Alpha 6 se convierten en niveles de Turbo si se conserva el guardado. El nitrógeno continúa por separado. Evita a los peatones o pagarás hasta $300.

Sigue los puntos amarillos hasta una bahía derecha. Usa el freno y detente dentro para visitar el restaurante. Elige el producto con el ratón, la pantalla táctil o las teclas 1 a 6. La barra original cubre el 90 % del circuito. En el editor abre **Cápsulas** y selecciona **Comercio** para cambiar precios y recuperación. Consulta [ejemplos con el asistente y capturas](RUTA.md).

## Jugar a las otras demostraciones

Pulsa F5 y elige Nueva partida. Usa **A y D** para desplazarte, **Espacio** para saltar, **Mayús** para correr, **F** para lanzar un pulso, **I** para consultar la bolsa y **Esc** para pausar. Mantener el salto permite subir más. En el móvil arrastra el pulgar izquierdo y usa los botones de la derecha. En el bosque salta sobre los enemigos y activa la bandera. En la fortaleza recoge los cristales y la estrella para ampliar el alcance del pulso, consigue la llave, cruza la puerta y derrota al Rey del eclipse. Al ganar puedes comenzar otra ronda.

Para 3D abre Bosque abandonado. El botón 2D de ese editor muestra el plano superior del mundo. Usa WASD, Mayús y Espacio. Gira la cámara con el botón derecho y lanza pulsos con F. Reúne los sellos para atravesar el portal.

## IA opcional y exportación

En Asistente IA descarga un GGUF del catálogo o elige un archivo compatible. En Configuración, 0 capas usa CPU. Híbrido reparte las capas. GPU solicita la descarga completa al dispositivo. Si la memoria es insuficiente, reduce las capas o el contexto. El portátil incluye llama.cpp con Vulkan. La opción CUDA requiere un servidor de llama.cpp compatible y sus bibliotecas en tools/llama-cuda, además de un controlador compatible. Revisa la propuesta antes de confirmarla. Haz pedidos cortos y guarda tras cada etapa. No es necesario activar la IA para construir o jugar.

En Exportar selecciona Windows, Web o Android y una carpeta escribible. Para Android instala primero Java y el SDK desde Configuración tras revisar sus licencias. Se requiere Internet para obtener esas dependencias. Usa un identificador propio. El APK se firma para pruebas con una clave local. Una compilación diferente con la misma identidad y otra firma no puede sustituir una instalación previa. Respalda tus datos antes de cambiar de versión. Los modelos y el editor quedan fuera del juego.

Versión alfa para pruebas. Consulta README.md, TEST_REPORT.md e IMPLEMENTATION_STATUS.md en el repositorio para conocer las comprobaciones y limitaciones.

## Consejos de edición

- En proyectos 2D anteriores pulsa **+ Cielos** para incorporar el atlas nuevo. Selecciona un cielo y pulsa **Aplicar fondo**. Para colocar una nube suelta, arrástrala al punto indicado por la previsualización.
- Selecciona la capa de destino o pulsa **Auto** para que el recurso elija su capa. Enfoque y Aislamiento solo cambian tu vista de trabajo. Las opciones de visibilidad y opacidad sí se guardan en el juego.
- En **Historia** ordena introducciones, áreas, jefes, transiciones y finales. Cada paso de área o jefe abre una zona ya creada en **Mundos**. En **Misiones** configura el objetivo, la ruta alternativa y si se puede omitir. Para condicionar una recompensa, en **Eventos** elige un disparador, añade comparaciones y encadena las acciones.


- En 2D selecciona con Mayús, pulsa Ctrl+G para agrupar o Ctrl+Mayús+G para separar. Ctrl+C y Ctrl+V copian objetos al centro de la vista, incluso en otra área del mismo proyecto. Usa Ctrl+Z y Ctrl+Y para recorrer cambios.
- En Propiedades puedes conservar una instancia como plantilla del proyecto o compartirla entre proyectos del equipo. En Personajes incorpora la ficha compartida y arrástrala desde la biblioteca.
- En 3D abre Personajes con una instancia seleccionada. Preparar personaje requiere huesos, pesos y movimientos compatibles. Valida la piel y asigna un perfil, altura de colisión y animaciones. Las medidas visuales se escalan respecto a una referencia de 1,75 m. Comprueba las dimensiones de tus importaciones.
- En Pruebas puedes iniciar desde el centro de la vista 2D. Esta posición solo afecta a la sesión de prueba. Al guardar, la vista de edición y el área elegida se conservan en el NLS.
- Si una propuesta de la IA omite un elemento, señala el área y las coordenadas del cambio en otra instrucción. Revisa las áreas y los parámetros antes de confirmar. Una propuesta válida todavía puede contener decisiones creativas distintas de las esperadas.

## Crear con ayuda o desde cero

Pulsa **Crear videojuego 2D** o **Crear videojuego 3D**. Las preguntas se pueden omitir. **Desde cero** abre un proyecto vacío o el formulario 2D. **Crear con plantilla** usa la base y protagonista seleccionados. **Sorpréndeme** combina opciones locales al azar sin cargar un modelo. **Pedir propuesta** usa el GGUF activo. Si no tienes uno, impórtalo o elige un modelo del catálogo y pulsa **Descargar**. Lee la propuesta y pulsa **Usar esta propuesta**. La primera escena se puede editar, probar con F5 y guardar con Ctrl+S. **Crear después de abrir** conserva un personaje o coche de la biblioteca para poder probar mientras preparas el tuyo.

## Cápsulas y gráficos

Selecciona el área en la barra superior. En **Cápsulas** instala una capacidad, cambia su parámetro y elige otra área para reutilizarla. Si hay varias instancias del mismo tipo se aplica la última. Elimina primero las dependientes. Ciudad y Arboleda crean instancias editables. Al regenerar la distribución se conservan las que bloqueaste y los objetos ajenos al generador. Al quitar la lluvia se mantienen los efectos que puede usar otra cápsula, incluidos el pavimento mojado y el ambiente. Usa **Deshacer** para revertir la operación completa.

En **Gráficos**, Equilibrado usa Compatibility. Avanzado y Cinematográfico solicitan Forward+ en Windows y Mobile en Android al exportar. Web mantiene Compatibility. El editor muestra el renderizador actual. Elige entre los dos cielos HDR incluidos y el cielo procedural. Activa Agua en un río o circuito y Lluvia en el área activa. Elige una instancia para editar mapas PBR por canal. Usa archivos PNG y registra su licencia para exportar. Los canales no editados conservan los materiales originales.

## Modelos y recursos

En Windows abre **Modelos 3D** e instala Blender si quieres generar variantes. Es una descarga opcional. Elige una receta, color, escala, detalle y, donde corresponda, plantas o curva. **Crear GLB en la biblioteca** incorpora el resultado al proyecto. También puedes seleccionar un recurso con receta y crear una variante. Desde Asistente IA pide «Genera con Blender una torre azul de ocho plantas». Revisa la receta antes de confirmar. En **Mundos** puedes seleccionar un nuevo vehículo de carrera generado. Los modelos se guardan en el NLS. Los videojuegos no necesitan Blender ni Qwen.

## Administrar mundos

En **Mundos** se enumeran las áreas del proyecto y sus vistas esquemáticas (no son capturas del renderizador). Elige una para editarla, cambia su nombre o utiliza las flechas para reordenarla. Duplicar crea nuevos identificadores de objetos y capas. Eliminar conserva al menos un área y protege los destinos explícitos de historia, salidas y reglas. Las salidas con destino cero siguen el orden nuevo. Los cambios se pueden deshacer. El botón **Mostrar propiedades y ajustes** abre las opciones técnicas de la zona seleccionada.

**Nueva área** abre un diálogo independiente con nombre, plantilla, dimensiones, recorrido y descripción opcional. En 2D, elige Vacía si quieres que Qwen seleccione la base jugable. En carreras puedes escoger uno de los cuatro circuitos. Después de crearla, escribe o revisa la descripción en **IA · Solo esta área**; el modelo se puede descargar o importar allí mismo. Genera una propuesta y aplícala después de revisarla. Las operaciones de esta sección no pueden cambiar otras áreas, las vidas generales, la economía ni la configuración global. Si el modelo no está instalado o el plan se rechaza, se conserva el área y puedes corregir la solicitud. La generación usa las plantillas y herramientas disponibles, no geometría ni géneros arbitrarios.

En la lista de capas, un clic selecciona la capa sin cambiar de panel; doble clic abre sus propiedades. **Grupo…** asigna un nombre común a varias capas para controlar su visibilidad y bloqueo desde Capas. Los grupos de objetos son independientes y se crean con Mayús y Ctrl+G.
