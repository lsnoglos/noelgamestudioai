extends SceneTree
const T=preload("res://ai/tools.gd")
const F=preload("res://editor/racing.gd")
var fail=0
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: fail+=1
func _init():
	var d=F.create()
	var t=T.new()
	var request="Cambia a una ciudad nocturna lluviosa con reflejos y un deportivo rojo"
	var w=t.compact(d,1,request)
	check(w.guide.length()<1550 and not "Bosque abandonado" in w.guide and not "combat" in w.guide,"Contexto de composición filtrado")
	check(w.schema.properties.light["enum"]==["noche","medianoche","madrugada"],"Hora nocturna sin ambigüedad")
	var value=w.decode.call({"city":5,"rain":.86,"light":"noche","reflections":1.2,"vehicle":"coupe","color":"rojo"})
	var next=t.plan(d,1,value)
	check(next and next.levels[1].course.biome=="Ciudad" and F.Road.player(next.levels[1]).paint=="#d91b27" and F.C.read(next.levels[1],"light")==21 and d.levels[1].course.biome=="Campo","Plan y dependencias")
	value.ops.append({"tool":"race.paint","color":"ruta no válida"})
	check(not t.plan(d,1,value),"Cancelar el plan completo")
	var opts=t.compact(d,1,"Cambia el perfil gráfico a Avanzado")
	check(t.plan(d,1,opts.decode.call({"profile":"Avanzado"})).graphics.advanced,"Seleccionar perfil")
	var wx=t.compact(d,0,"Genera con Blender una casa")
	var studio=preload("res://editor/model_studio.gd")
	check(studio.TYPES.size()==14 and studio.compact().schema.properties.kind["enum"]==studio.TYPES,"Catálogo completo conserva las 14 recetas")
	check(wx.schema.properties.kind["enum"]==["Casa"],"Solicitud explícita restringe el tipo de receta")
	var wall=t.compact(d,0,"Genera con Blender un muro de ladrillo rojo")
	check(wall.schema.properties.kind["enum"].has("Composición") and wall.schema.properties.parts.items.properties.shape["enum"]==["brick_wall"],"Solicitud de muro usa composición, no catálogo antiguo")
	quit(1 if fail else 0)
