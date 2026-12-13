# Noel Game Studio AI · Inicio rápido

Descomprime la carpeta completa en una ubicación de Windows x64 en la que tengas permiso de escritura. Abre **NoelGameStudioAI.exe** y conserva a su lado el PCK y la carpeta tools. Para actualizar usa una carpeta nueva. Guarda tus NLS en Documentos.

## Tu primer juego

1. Abre **Noel Adventure** en Inicio. También puedes abrir el NLS o crear un proyecto 2D con la plantilla Plataformas. El proyecto vacío requiere que coloques suelo y un jugador por área.
2. Arrastra un objeto desde la biblioteca inferior. Usa el botón derecho para desplazar, la rueda para ampliar y Mayús para seleccionar varias instancias. En Propiedades cambia su apariencia, tamaño o comportamiento. El pincel y el rectángulo usan el recurso que elijas tras seleccionar la herramienta. Para bloques de 64 px configura una cuadrícula de 64.
3. En **Mundos** cambia las medidas y crea áreas. Una salida con destino cero avanza a la siguiente área o termina el juego. Puedes indicar el número de otra área desde 1. En Capas ajusta orden, visibilidad y parallax. Mantén el factor en 1 en las capas físicas.
4. Abre **Noel Character Studio 2D**. Carga una plantilla o establece columnas y filas antes de importar una imagen. Edita los fotogramas, asigna una secuencia con índices desde 1 y ajusta el comportamiento. Declara tu permiso en el campo de licencia. Guarda en la biblioteca y arrastra la nueva ficha al mapa.
5. Configura vidas y dificultad en Menús, teclas y posiciones táctiles en Controles y las pistas en Audio. Guarda con Ctrl+S. Para importar un proyecto anterior abre su archivo .noel y guarda la copia NLS.

## Jugar

Pulsa F5 y elige Nueva partida. Usa **A y D** para desplazarte, **Espacio** para saltar, **Mayús** para correr, **F** para lanzar un pulso, **I** para consultar la bolsa y **Esc** para pausar. Mantener el salto permite subir más. En el móvil arrastra el pulgar izquierdo y usa los botones de la derecha. En el bosque salta sobre los enemigos y activa la bandera. En la fortaleza recoge los cristales y la estrella para ampliar el alcance del pulso, consigue la llave, cruza la puerta y derrota al Rey del eclipse. Al ganar puedes comenzar otra ronda.

Para 3D abre Bosque abandonado. El botón 2D de ese editor muestra el plano superior del mundo. Usa WASD, Mayús y Espacio. Gira la cámara con el botón derecho y lanza pulsos con F. Reúne los sellos para atravesar el portal.

## IA opcional y exportación

En Asistente IA descarga un GGUF del catálogo o elige un archivo compatible. Empieza en CPU y ajusta las capas de GPU en Configuración. El portátil incluye llama.cpp con Vulkan. Revisa la propuesta antes de confirmarla. Haz pedidos cortos y guarda tras cada etapa. No es necesario activar la IA para construir o jugar.

En Exportar selecciona Windows, Web o Android y una carpeta escribible. Para Android instala primero Java y el SDK desde Configuración tras revisar sus licencias. Se requiere Internet para obtener esas dependencias. Usa un identificador propio. El APK se firma para pruebas con una clave local. Una compilación diferente con la misma identidad y otra firma no puede sustituir una instalación previa. Respalda tus datos antes de cambiar de versión. Los modelos y el editor quedan fuera del juego.

Versión alfa para pruebas. Consulta README.md, TEST_REPORT.md e IMPLEMENTATION_STATUS.md en el repositorio para conocer las comprobaciones y limitaciones.

## Consejos de edición

- En 2D selecciona con Mayús, pulsa Ctrl+G para agrupar o Ctrl+Mayús+G para separar. Ctrl+C y Ctrl+V copian objetos al centro de la vista, incluso en otra área del mismo proyecto. Usa Ctrl+Z y Ctrl+Y para recorrer cambios.
- En Propiedades puedes conservar una instancia como plantilla del proyecto o compartirla entre proyectos del equipo. En Personajes incorpora la ficha compartida y arrástrala desde la biblioteca.
- En 3D abre Personajes con una instancia seleccionada. Preparar personaje requiere huesos, pesos y movimientos compatibles. Valida la piel y asigna un perfil, altura de colisión y animaciones. Las medidas visuales se escalan respecto a una referencia de 1,75 m. Comprueba las dimensiones de tus importaciones.
- En Pruebas puedes iniciar desde el centro de la vista 2D. Esta posición solo afecta a la sesión de prueba. Al guardar, la vista de edición y el área elegida se conservan en el NLS.
- Si una propuesta de la IA omite un elemento, señala el área y las coordenadas del cambio en otra instrucción. Revisa las áreas y los parámetros antes de confirmar. Una propuesta válida todavía puede contener decisiones creativas distintas de las esperadas.
