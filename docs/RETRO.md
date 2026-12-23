# Noel Retro Studio · versión experimental

Extrae el editor Windows x64 en una carpeta nueva. En Inicio elige Editar ROM y la consola. No se requieren servicios de IA. El reproductor incluye una copia íntegra de la ROM elegida o de su versión editada. Mantén tus fuentes y parches por separado. El paquete exportado no es un parche.

## Preparación en Windows

1. Instala [7-Zip x64](https://www.7-zip.org/) en la ubicación predeterminada. Pulsa Instalar motor local. Se descarga el [paquete oficial 4.2.3 de EmulatorJS](https://github.com/EmulatorJS/EmulatorJS/releases/tag/v4.2.3) de unos 304 MB. El instalador comprueba SHA-256 antes de extraer los archivos de los tres sistemas. Usa curl de Windows y admite una instalación alternativa mediante tools/retro/install.ps1 con destino en la subcarpeta retro-4.2.3 del perfil del editor.
2. Para exportar APK abre en Inicio **Configuración y hardware** e instala Java y Android. El dispositivo necesita Android 8 o posterior y WebView actualizado. Para abrir los EXE se requiere Windows x64 y Microsoft Edge WebView2 Runtime.
3. Abre una ROM propia descomprimida. Elige un nombre corto y confirma tus derechos de uso. Para conservar la versión exacta evita cambiar bytes. Selecciona el destino y una carpeta. Guarda la carpeta completa del juego en Windows, incluidas las DLL, la licencia y game. En Android instala el APK de prueba con firma local.
4. Prueba primero con un título de creación propia. No se incluyen juegos ni claves ni cartuchos descargados. Revisa los derechos de los datos y de cada núcleo antes de compartir una exportación. No presupongas que se permite su venta. El instalador necesita conexión una vez. La emulación funciona localmente.

## Qué guarda y qué reconoce

- NES .nes con iNES o NES 2.0. Valida el tamaño declarado e informa del mapper.
- SNES .sfc y .smc con detección heurística de cabecera LoROM, HiROM y ExHiROM. Contempla cabecera adicional de 512 bytes. Puede rechazar variantes válidas.
- Nintendo 64 .z64, .v64 y .n64. Identifica el orden de bytes sin transformar el contenido guardado. Máximo 64 MiB.
- La vista hexadecimal utiliza direcciones del archivo, no de la CPU. Ir acepta desplazamientos hexadecimales sin prefijo. Aplicar cambia un byte. Hay hasta 4096 ediciones y deshacer. Guardar copia genera una nueva carpeta y verifica el SHA-256 de origen y de salida.
- No se interpretan mapas, rutinas ni personajes. No se corrigen automáticamente CRC internos. Las ROM modificadas pueden dejar de arrancar. No se transfieren partidas previas, BIOS ni periféricos. Las variantes con distinta huella tienen almacenamiento separado. El empaquetado no garantiza fidelidad, compatibilidad, rapidez o guardado en todos los juegos.
- [EmulatorJS](https://github.com/EmulatorJS/EmulatorJS/tree/v4.2.3) ejecuta FCEUmm, Snes9x y ParaLLEl N64 en WebAssembly. El APK usa WebView con recursos locales sin permiso de Internet. El EXE usa WebView2 con carpeta virtual. No hay recompilación del cartucho a instrucciones ARM o x86. N64 es especialmente sensible a WebGL, GPU y controladores.

## Pruebas

Ejecuta `godot --headless --script tests/retro.gd` y `godot --headless --script tests/retro_ui.gd` con un perfil temporal. El flujo retro.yml compila los dos reproductores, instala el motor en directorios efímeros y utiliza programas de diagnóstico originales. El diagnóstico azul de N64 usa IPL3 de [libdragon](https://github.com/DragonMinded/libdragon/tree/e356bf3f56f7afbf7e5246329562f145965cfdfc/boot), bajo Unlicense. La señal de inicio del motor por sí sola no demuestra que el cartucho haya ejecutado una pantalla correcta. Las pruebas en hardware físico quedan separadas.

### Estado de la prueba interactiva

NES y SNES mostraron los colores de diagnóstico en Windows y Android virtual. No se ha validado una partida completa. N64 permite importar y empaquetar, pero falló la prueba de vídeo en ambos destinos. Windows registró un desbordamiento de pila en WebAssembly. El flujo compara capturas con los colores de prueba mediante retro/frames.py. La ausencia de imagen esperada en NES o SNES detiene la compilación. Para N64 se emite una advertencia mientras continúe experimental.
