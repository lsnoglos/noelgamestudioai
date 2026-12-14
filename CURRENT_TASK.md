# Evolución gráfica · 14 de diciembre de 2026

Base comprobada · [Alpha 3](https://github.com/lsnoglos/noelgamestudioai/releases/tag/v0.2.0-alpha.3) en 9ede1a4. Sus cuatro flujos de Actions terminaron correctamente. Se conserva Godot 4.7.2, el exportador de la aplicación y NLS 1.

1. Registro de cápsulas por área con tipos, versiones, dependencias y transacciones compartidas entre panel y herramientas. Las copias activas se pueden ajustar o retirar sin alterar las anteriores. Se preservan mapas PBR al teñir por superficie. Pasaron capsules (29), drive (33), race_scene (30) y acceptance (46). Se capturó la referencia de cinco vistas de Alpha 3 con tests/compare.gd. Las cápsulas de ambiente y generación se conectan en los siguientes bloques.
2. Graphics Studio, cinco perfiles, PBR por instancia, HDRI, agua, lluvia y superficies mojadas. Pasaron las 11 pruebas de graphics y la prueba visual en Compatibility con Mesa. Los modos de GPU dedicada siguen pendientes de medición.
3. Model Studio con 14 tipos de receta. Generamos y validamos 10 GLB del catálogo con Blender 4.3.2. La prueba de integración lanzó Blender desde el servicio, importó una casa de 712 caras y recuperó su receta del NLS. Falta medir la descarga opcional en Windows.
4. Cuatro circuitos actualizados con el catálogo de Blender, cápsulas y taller iluminado. Pruebas de conducción, planes, edición y generación aprobadas. Ver docs/COMPARATIVA.md para los cinco pares de capturas, mediciones y advertencia de cierre de Mesa.
5. Guía inicial y planes compactos. Ambos GGUF locales cambiaron Campo por una ciudad nocturna mediante siete operaciones. Se verificaron ambos NLS y sus exportaciones Android. Ver docs/QWEN.md. Las 19 pruebas de compilación pasaron en Linux con 264 comprobaciones individuales.
6. Pendiente · validación, empaquetado, emulador y publicación con verificación de descargas.
