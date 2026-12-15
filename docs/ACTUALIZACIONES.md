# Actualizaciones de Noel Game Studio AI (Windows x64)

La primera versión con este actualizador se instala una vez desde el ZIP completo. Extrae todos sus archivos en una carpeta con permisos de escritura. No borres los proyectos ni la carpeta tools de la instalación anterior si aún contienen tus recursos instalados.

## Actualizar

1. Guarda cualquier NLS abierto y vuelve a Inicio.
2. Pulsa **Buscar actualizaciones**. Se consulta el repositorio oficial, incluyendo prereleases Alpha.
3. Si hay una versión posterior, pulsa **Descargar e instalar** y confirma.
4. El editor se cierra y un proceso independiente de Windows compara SHA-256, descarga los grupos necesarios, verifica cada archivo, conserva un respaldo y reinicia el editor. La consola muestra el estado. El resultado se conserva en update-result.txt.
5. Para retroceder, vuelve a Inicio → Buscar actualizaciones → Restaurar versión anterior.

No es necesario pegar una URL ni instalar versiones intermedias. La consulta no instala nada sin confirmación. No necesita privilegios de administrador si la carpeta es escribible.

## Paquetes acumulativos

Cada publicación incluye el ZIP completo y NoelStudio-Update.json, NoelStudio-core.zip y NoelStudio-tools.zip. El grupo core contiene PCK, actualizador y scripts ligeros; tools contiene ejecutables, llama.cpp y plantillas del motor. El manifiesto declara las huellas individuales y de cada ZIP. Si los archivos de un grupo ya coinciden, no se descarga ese grupo. No es un parche binario: un grupo modificado se descarga completo.

Los archivos no gestionados por la publicación no se reemplazan: NLS, modelos GGUF, Blender, TripoSR, instalaciones Java/Android, preferencias y datos del usuario. Solo se sustituyen los archivos oficiales que difieren; no se eliminan recursos antiguos. El respaldo activo reside en .noel-update.

## Seguridad y validación

La consulta y descargas usan HTTPS y el repositorio fijo. SHA256SUMS.txt protege la integridad del manifiesto; se verifican hashes y tamaños de los paquetes y archivos. Se rechazan rutas no autorizadas, ZIP incompletos, versiones anteriores y archivos corruptos. SHA-256 no constituye una firma digital independiente del repositorio. El instalador espera a que termine el proceso del editor y usa sustitución por archivo con respaldo, sin modificar la configuración de seguridad global de Windows.

Si la instalación falla, el instalador intenta restaurar los archivos originales. No se garantiza atomicidad global frente a un apagado forzado; conserva los respaldos y evita reiniciar si no logra recuperar. Si el editor no arranca, el script NoelUpdate.ps1 admite -Rollback desde PowerShell (cierra antes todos los editores). No borres .noel-update hasta confirmar el funcionamiento.

Las pruebas incluyen selección de versiones Alpha, correspondencia entre ZIP completo y manifiesto, actualización de un portátil real antes de abrir tres NLS, y transacciones de prueba en Windows (herramientas iguales y distintas, rechazo de corrupción y rutas externas, conservación de archivos y restauración).
