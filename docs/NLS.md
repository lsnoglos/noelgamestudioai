# Noel Game Studio Project · NLS 1

NLS significa Noel López Sosa. El contenedor ZIP32 tiene rutas relativas y tres clases de entrada.

| Entrada | Contenido |
| --- | --- |
| `manifest.json` | Identidad, tipo, versión de archivo, aplicación compatible, modo, nombre, autor, fechas UTC, descripción, dependencias, hash del documento e inventario |
| `project.json` | Documento de edición en UTF-8 con áreas, instancias, materiales, capas, comportamientos, fotogramas, pistas, configuración, reglas, memoria local e historial |
| `resources/<sha256>.<ext>` | Una copia por contenido y extensión. Incluye el catálogo del proyecto para que siga siendo editable en otra instalación |

Los objetos referencian una clave de `assets` y tienen un ID de instancia. Una sola imagen puede contener numerosos recortes de atlas. La ruta de almacenamiento del proyecto no se incluye. Los recursos integrados se identifican por su hash en el paquete y se resuelven desde el espacio de trabajo al importar. El inventario guarda los bytes, el hash y la licencia, y las fichas del documento guardan la autoría declarada. Se pueden abrir .noel JSON con sus recursos locales en la carpeta resources adyacente. El campo mode ausente significa 3D. La interfaz pide destino NLS al migrar y conserva el archivo original.

Los ejes de 2D son X hacia la derecha e Y hacia abajo en píxeles. Las posiciones corresponden al centro de las instancias. La cuadrícula se configura por área. Durante la edición se utiliza la posición del documento. Durante la partida la posición en pantalla de un elemento decorativo depende del factor de parallax, la velocidad y el desplazamiento de la cámara. Las capas físicas requieren factor 1 y sin repetición. El orden de la lista de capas decide qué se dibuja encima. 3D usa metros, eje vertical Y y planta X/Z. El mapa 2D del modo 3D no transforma un proyecto.

## Escritura y recuperación

El editor prepara el archivo junto al destino, vuelve a abrirlo, valida su contenido, conserva la versión anterior como .bak y finalmente renombra el temporal. El registro reciente y las miniaturas viven en el perfil local. Cada 45 segundos una edición pendiente puede generar un documento JSON de recuperación. El espacio de trabajo está en `user://work/<id>/`, con medios por hash, y permite actualizar el documento sin recomprimir toda la biblioteca. Un fallo de lectura no sustituye la sesión activa. Se puede abrir la copia anterior y guardarla con otro nombre. Hay hasta 40 pasos de deshacer y 100 entradas descriptivas de historial. Los pasos de deshacer se mantienen durante la sesión.

## Límites de confianza

Se rechazan nombres fuera del inventario, rutas no admitidas, enlaces simbólicos, cifrado, índices duplicados, ZIP64, archivos con comentarios finales, discrepancias de identidad y recursos sin correspondencia. Antes de descomprimir se acotan el índice central, el tamaño acumulado a 512 MiB, cada documento a 16 MiB, cada medio a 128 MiB y el índice a 5100 entradas. Solo se escriben medios con nombre calculado a partir del hash tras validar la referencia. Los límites no sustituyen un análisis de malware. SHA-256 detecta alteraciones accidentales y no acredita la identidad del autor.

El lector admite GLB autocontenido, PNG, WAV, MP3 y OGG. Los glTF se convierten durante la importación. El formato no ejecuta scripts ajenos ni admite binarios de herramientas o pesos generativos. Las credenciales y el almacén de firma no se copian. Un proyecto compartido conserva el texto del historial, la memoria y las notas que se hayan escrito en él. Revisa ese contenido antes de compartir. El juego exportado usa otra selección de campos y descarta esos datos.

## Campos opcionales de la alfa de carreras

Se mantiene la versión 1. La ausencia de estos campos conserva los controladores anteriores. Para editar un proyecto que los utiliza se necesita una versión que conozca sus comportamientos.

| Campo | Uso |
| --- | --- |
| `racing` y `levels[].course` | Controlador de carreras 3D. El proyecto guarda modelos de tráfico, economía, corazones, nitrógeno y vidas. La pista guarda ambiente, longitud, densidad, curvas y semilla. Cada área necesita un jugador visible para exportarse. |
| `components` y `paint` del automóvil | Velocidad en km/h, aceleración, frenado, manejo, motor y color. El módulo se expresa en metros. |
| `sequence` | Hasta 150 pasos. Referencias por identificador entre pasos y por índice desde cero hacia las áreas. Sin secuencia se conserva la salida normal de la zona. |
| `rules` | Comparaciones conjuntas, temporizadores, ejecución única y acciones adicionales. La acción de transición numera las áreas desde 1. Se validan hasta 12 condiciones y 12 acciones adicionales por regla. |
| `menu.items` y `menu.pictures` | Hasta 100 elementos con posición y tamaño relativos. Hasta 64 imágenes PNG por hash, incluidas en el inventario. |
| `touch` | Desplazamiento de cámara y calibración opcional del acelerómetro. |

El NLS guarda el diseño. El archivo local de partida usa el identificador de `racing.save_id` y un sufijo independiente para la vista previa. El saldo, las mejoras, los ajustes y el punto de reanudación permanecen en ese archivo local. La exportación descarta memoria, historial y medios sin usar. El modo visual de capas se queda en el editor.

## Extensiones opcionales de Alpha 4

Se conserva la versión 1 del contenedor. Sin perfil ni cápsulas, los documentos antiguos siguen con sus valores de iluminación y geometría. Se comprobó la apertura de la descarga original de Alpha 3 en el nuevo PCK.

- Cada área puede tener hasta 64 entradas en `capsules`. Una entrada contiene `uid` (16 dígitos hexadecimales), `key`, `version` (1) y un `value` numérico con rango y tipo definidos en el catálogo. La última instancia de cada tipo prevalece. Se comprueba que los requisitos estén instalados antes de la instancia. Eliminar una dependencia necesaria invalida el cambio. Las instancias que crea Ciudad o Arboleda se guardan como objetos editables con un campo `generator`.
- `graphics.profile` elige un conjunto de valores. `graphics.maps` contiene las fichas de texturas por SHA-256. Cada mapa de `pbr` se resuelve mediante esa tabla. La textura se incluye en el inventario y el paquete una sola vez. Al modificar una instancia se duplican los materiales de sus superficies sin editar el GLB compartido.
- Una ficha GLB generada incluye la receta declarativa `kind, color, floors, scale, bend, high`. Seleccionar el recurso permite solicitar una variante. Cargar un proyecto o jugar nunca inicia Blender. El editor comprueba las claves, rangos, tipo y color de una receta antes de iniciar el programa instalado. Las entradas de NLS carecen de autoridad para escoger el binario, el script y las rutas de trabajo.
- Las operaciones aprobadas desde Qwen se anotan en `memory`. El empaquetador excluye esa memoria, los modelos y los programas auxiliares del juego.

## Servicios de ruta desde Alpha 6

El contenedor sigue en versión 1. Las entradas de cápsula admiten un diccionario opcional `options` con claves y rangos por tipo. Turbo guarda duración y aumento, Peatones guarda cruces y Comercio guarda precio y recuperación por producto. El resto usa el parámetro principal `value`. Si falta una opción se resuelve el valor de catálogo. Se valida cada entrada y se rechazan claves desconocidas. Configurar y duplicar conservan opciones independientes. El juego exportado necesita los parámetros y los módulos de ejecución, nunca el modelo de lenguaje.

La muestra pública conserva `racing.save_id` de Alpha 6. El archivo de partida mantiene el orden de las diez mejoras. El segundo valor conserva el nivel y ahora regula el tiempo de recarga de Turbo. El punto de guardado guarda velocidad, salto, saltos disponibles, carga de nitrógeno, energía, impulsos, recarga y duración restante, parada activa y última parada. Los guardados antiguos arrancan con la barra y los impulsos completos cuando se instalan estas cápsulas. Instalar un proyecto NLS no transfiere los datos del jugador entre dispositivos.

## Política opcional LAN

`lan` es opcional y se admite únicamente con el controlador `racing`: `{ "mode": "LAN" | "Individual", "players": 2..4, "discovery": boolean, "version": 1 }`. Ausencia equivale a modo individual. No se guardan IP, identidades de jugadores, sala, sockets ni progreso de la sesión. La política se exporta a Windows, Android y Linux; se omite en Web. El formato NLS se mantiene en versión 1.

## Ajedrez LR

En NLS 1 el campo opcional chess de proyectos 2D selecciona el tablero por turnos. Incluye palette (entero 0 a 2), level (entero 0 a 10) y cpu (booleano). Se crea con café, nivel 6 y computadora. Sin ese campo continúa el juego de plataformas. No incluye ejecutables ni rutas. Se requiere un editor compatible para jugar esta modalidad.

## Noel Asset Studio

En NLS 1 una ficha GLB puede guardar `ambient_clip`, nombre de animación de hasta 128 caracteres. El valor predeterminado vacío mantiene la escena estática. En partida, las instancias que no son actores repiten el clip si existe. Los personajes conservan su controlador habitual. Las versiones antiguas ignoran este campo opcional. La biblioteca editable permanece fuera del NLS. El proyecto incorpora la variante GLB elegida por hash, junto con su licencia y colisiones.

## Aventuras laterales 2.5D

Extensión opcional de NLS 1 para documentos 2D mediante `tableau: 1`. Sin el campo se conserva el comportamiento habitual. Otras versiones de la extensión se rechazan. Cada nivel guarda su escena en `set`, incluidos panorama, diálogo, objetivo, uso del suero y lista de instancias. Cada instancia tiene cuatro referencias de articulación, numéricas para ilustraciones incorporadas o por clave del catálogo para dibujos PNG locales con hash. Los paneles y el generador usan las restricciones de runtime/tableau.gd. La partida exportada incluye los cuatro atlas WebP del motor y las piezas personalizadas referenciadas. El NLS conserva los dibujos personalizados y necesita un editor compatible para resolver los atlas integrados. No abrir estas aventuras en una edición anterior. [Guía y pruebas](TALLER_25D.md).
