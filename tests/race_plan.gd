extends SceneTree
func _init():
	var d=preload("res://editor/racing.gd").create()
	var tools=preload("res://ai/tools.gd").new()
	var prompt="Añade un circuito costero, aumenta el tráfico, coloca árboles, crea un automóvil conducible y permite mejorar su velocidad utilizando dinero."
	var shape=tools.compact(d,0,prompt)
	var raw={"race.vehicle":{"asset":"coupe","top":165},"race.circuit":{"biome":"Costa","length":3200,"traffic":1.5},"race.traffic":{"value":1.6},"race.trees":{"asset":"cedro","count":4},"race.workshop":{"price":90}}
	var result=tools.plan(d,0,shape.decode.call(raw))
	var ok=result and shape.schema.required.size()==5 and "cedro" in shape.guide and result.levels.size()==5 and result.levels.back().course.traffic==1.6 and result.levels.back().objects.back().asset=="cedro" and result.racing.price==90
	raw["race.traffic"].value=42
	ok=ok and not tools.plan(d,0,shape.decode.call(raw)) and d.levels.size()==4 and d.racing.price==60
	print("PASS " if ok else "FAIL ","Catálogo selectivo y rechazo transaccional de carreras")
	quit(0 if ok else 1)
