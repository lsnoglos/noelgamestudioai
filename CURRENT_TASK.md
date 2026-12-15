# Corrección de CI · Alpha 17 no publicada

Actions 49466856477: todas las validaciones declarativas pasaron; Blender 4.0.2 instalado con apt sin recomendaciones falló al exportar GLB por falta de numpy y avisó de ausencia de Draco. Se usa Blender oficial 4.5.13 con SHA-256 publicado, preflight numpy y exportador, prueba GLB obligatoria antes de empaquetar. Windows 49466856437: fallo intermitente en la prueba de baja LAN; la prueba anterior teletransportaba al invitado mientras podían llegar controles pendientes. Se espera que el anfitrión reciba movimiento cero, piso y fin de protección, se calcula apuntado a centro de hitbox, se comprueba consumo de munición, baja real, sincronización y reaparición; diagnósticos si falla. Causa exacta del fallo LAN no demostrada hasta repetir CI. No se cambia la lógica de combate ni se omiten pruebas. Android y Web pasaron. Pendiente nueva ejecución.

---

# Corrección de prueba del catálogo · Alpha 16 no publicada

Windows 49465960104 y Alpha 49465960112 fallaron en tests/composition.gd: la prueba esperaba 14 opciones incluso al solicitar Casa. Se actualiza para verificar las 14 recetas completas, el filtro explícito Casa y el enrutamiento de muro a composición brick_wall. Android y Web pasaron. No se llegó a ejecutar la generación real del muro. Se mantienen todas las pruebas y la política de rechazo; pendiente CI de la corrección.

---

# Composición procedural Blender desde Alpha 15

Nueva composición acotada de primitivas, ladrillos y escaleras, repetición, materiales PBR y colisiones. Se conserva el catálogo de 14 recetas, se restringe el tipo solicitado y se rechazan propuestas incompatibles. Interfaz de muro manual y plan de modelo con Qwen. tests/procedural_models.gd y prueba real Blender en CI Linux; pendiente validar Actions, Qwen y Blender Windows. Guía docs/PROCEDURAL_MODELS.md. No se modifican Racing, red de combate ni el actualizador. Limitaciones: sin rotación por pieza, booleanas, rigging ni texturas fotográficas.

---

# Combate LAN · primer incremento desde Alpha 14

Rama feature/combat-lan: cápsula arena, protocolo FPS derivado de salas ENet, anfitrión autoritativo y snapshots, equipos, reaparición y clasificación, editor Multijugador y demostración Noel Combat. Se conservan Racing y modo individual. tests/combat_lan.gd incluye dos instancias aisladas, guardado y staging native/Web; añadido a CI. docs/COMBAT_LAN.md. Pendiente validar CI y dispositivos físicos. No se ha ejecutado Godot localmente. Modelos provisionales, sin predicción local ni puntos de reaparición editables todavía. Próximo: validar la actualización integrada y el combate entre equipos reales antes de acabado artístico.

---

# Corrección de restauración · Alpha 13 no publicada

Actions 49456435026: instalación real de Alpha 13 y prueba de actualización desde Python correctas; el rollback falló al enumerar el JSON de archivos en Windows PowerShell. Se usa un objeto con esquema y array files, se valida cada ruta y se restaura individualmente. Se amplían casos de uno o varios registros y nueva dependencia. Las pruebas de Windows PowerShell pasan a updater-check antes de compilar paquetes; la prueba del portátil real sigue intacta. Pendiente CI. No se modifican juegos.

---

# Corrección del actualizador · Alpha 12 no publicada

Actions 49448712110: compilación y actualización real del portátil correctas (core 10.9 MB, tools sin cambios, tres NLS abiertos). La prueba adicional lanzada desde Python falló porque Get-FileHash no se encontró. Se sustituye por SHA-256 mediante .NET con lectura por flujo y se fija la ruta de módulos al motor de PowerShell activo. Prueba reforzada con PSModulePath ajeno y mensajes de rechazo específicos. Pendiente repetir todas las validaciones; no se desactivó ninguna prueba.

---

# Actualizador Windows desde Alpha 11

Rama feature/studio-updater: Inicio → Buscar actualizaciones, selección de Alpha superior, versión instalada, confirmación y rollback. Publicación acumulativa con grupos core/tools y manifiesto SHA-256; se omiten grupos iguales. Instalador PowerShell externo espera el cierre, valida, respalda y reinicia. Pruebas de detección, integridad, actualización del portátil real y transacciones de Windows incluidas en Actions. Pendiente verificar CI; no se ejecutó PowerShell/Godot localmente. Guía docs/ACTUALIZACIONES.md. No se modificaron las mecánicas de Racing ni combate. Siguiente: adaptar combate LAN.

---

# Combate 3D desde Alpha 10

Rama feature/combat-3d: cuatro cápsulas FPS/arsenal/shield/pulse_fx, estado independiente, apuntado, efectos y HUD, audio original, controles, compositor selectivo y exportación. Guía docs/COMBAT_3D.md. Prueba tests/combat3d.gd incluida en Linux y Windows. Pendiente validar Actions y aspecto real. No se ha ejecutado Godot ni Qwen localmente durante esta intervención. Siguiente: adaptador LAN de combate, equipos y reaparición por sesión. Conservar Racing y no repetir inferencias innecesariamente.

---

# Editor visual desde Alpha 9

Rama editor-visual. Primer incremento tras observar el editor en Windows:
- Selección independiente del encuadre, cámara por teclado, mano, encuadre de área y AABB de modelos.
- Mapa de longitud completa, curvas base y restaurantes reales; prueba aislada desde una distancia elegida. El módulo decorativo sigue siendo repetido.
- Botones nativos de Inicio de Racing editables y validados en NLS, misma rutina de dibujo en editor y runtime; acciones originales conservadas. Las demás pantallas internas todavía no son editables completamente.
- Personajes y Eventos muestran ajustes reales de Racing y accesos a cápsulas. Instalación directa del laboratorio con consentimiento. Misiones y reglas personalizadas siguen limitadas al modo individual.
- Prueba editor_visual incluida en Linux y Windows. Pendiente comprobar CI y experiencia visual física; no se ha ejecutado Godot localmente en esta intervención.
- Pendientes de siguiente incremento: colocación única a lo largo de ruta, edición individual de restaurantes, conductor y civiles con modelos/rig/animaciones propios, pantallas restantes y reglas personalizadas autoritativas en LAN.

No modificar mecánicas o reejecutar inferencia innecesariamente.

---

# Carreras LAN desde Alpha 7

Rama feature/local-lan creada desde 5d69af3. Godot 4.7.2, NLS 1.

1. Transporte ENet, anuncios UDP, versión, sala, IP manual, controles y desconexión en runtime/lan.gd. Prueba lan_room con dos instancias y un intento incompatible.
2. Política compartida por Multijugador y lan.configure. Qwen3 8B activó la red en el NLS público de Alpha 7. Guardado, deshacer y reapertura verificados. Intento válido de 126 + 28 tokens. Se corrigió la validación de enteros después de un primer rechazo de igual consumo.
3. Simulación autoritativa y mensajes acotados en race_field y race_wire. Pasaron 21 comprobaciones de cuatro jugadores, más drive (33) y journey (24). Sala, taller y HUD conectados. Se validaron 12 controles de sala con cuatro participantes y 22 comprobaciones de carrera con dos procesos de Godot. El invitado utilizó la plantilla nueva y el anfitrión abrió la copia de Qwen. Se exportó esta última a Windows desde Linux.
4. Consolidación: scripts de Linux y Windows ejecutan pruebas LAN; se valida la política NLS nativa, exclusión Web y permisos Android, y se comprueba la apertura de sala en el emulador. Documentación actualizada. La regresión final y publicación dependen de los resultados de Actions sobre el commit de fusión. No repetir inferencia de Qwen. Pendiente: prueba Wi-Fi entre dispositivos físicos y rendimiento.
