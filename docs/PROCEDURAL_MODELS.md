# Composición procedural de modelos 3D

En Modelos 3D se conservan las 14 recetas originales. La nueva sección Muro de ladrillos permite ajustar ancho, alto, grosor y color y crear directamente un GLB sin modelo de lenguaje. La sección Con Qwen permite describir un objeto e iniciar una propuesta dedicada de Blender; confirma el plan en Asistente IA.

Ejemplos:
- Genera con Blender un muro de ladrillo rojo de 5 m de ancho, 2.5 m de alto y 0.24 m de grosor.
- Genera con Blender una estructura con dos columnas metálicas y un dintel, dejando el hueco libre.
- Genera con Blender una plataforma rectangular con escaleras y cuatro luces de energía.

La composición utiliza box, cylinder, cone, sphere, brick_wall y stairs. Las dimensiones se expresan en metros (X ancho, Y arriba, Z profundidad); at usa la base vertical de cada pieza. Las piezas pueden repetirse. Las superficies PBR tienen color, rugosidad, metalicidad y emisión en el material energy. El vidrio es un acabado de color y baja rugosidad, no una superficie transparente refractiva. Los muros tienen geometría de ladrillos alternados y mortero. Las colisiones son cajas; las escaleras tienen una por peldaño y las formas curvas usan cajas aproximadas. Se guardan las recetas y colisiones en el NLS.

La receta es declarativa; nunca se ejecuta código generado por Qwen. Se limitan las dimensiones, repeticiones, cantidad de piezas, presupuesto de geometría y número de colisiones. Los pedidos simples de muro de ladrillo restringen las formas a brick_wall. Las recetas antiguas solicitadas por su nombre se restringen a ese tipo. Se permite rechazar una composición no representable, y se comprueba el tipo de la propuesta antes de aprobarla. No existe una garantía general de fidelidad semántica: revisa el plan.

No es todavía un modelador universal: no hay operaciones booleanas, extrusión arbitraria, rotación individual, texturas fotográficas, rigging ni personajes orgánicos. Las puertas y ventanas se construyen dejando huecos entre piezas. TripoSR sigue siendo una vía distinta.

Pruebas: tests/procedural_models.gd valida esquemas, rechazo, dimensiones y colisiones. La publicación incluye una ejecución de Blender real en Linux para generar/importar un muro y guardar/reabrir el NLS. Windows ejecuta las comprobaciones del editor y esquema. La inferencia local Qwen con estos nuevos esquemas y Blender de Windows se debe comprobar en el equipo del usuario.
