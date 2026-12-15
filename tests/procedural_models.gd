extends SceneTree
const S=preload("res://editor/model_studio.gd")
const G=preload("res://editor/model_geometry.gd")
const F=preload("res://editor/combat_arena.gd")
var errors=0
func _init(): run.call_deferred()
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1

func run():
	var wall=G.wall(5,2.5,.24,"#ad503b")
	check(S.valid(wall),"Validar muro procedural")
	check(G.boxes(wall)==[[0,1.25,0,5,2.5,.24]],"Colisión de muro con dimensiones exactas")
	var compact=S.compact("Genera con Blender un muro de ladrillo rojo")
	check(compact.schema.properties.kind["enum"].has("Composición") and compact.schema.properties.parts.items.properties.shape["enum"]==["brick_wall"],"No sustituir muro por montaña")
	check(S.compact("Genera con Blender una torre azul de ocho plantas").schema.properties.kind["enum"]==["Torre"],"Conservar receta explícita y restringir tipo")
	check(S.compact("Genera con Blender un elefante").schema.properties.kind["enum"].has("No compatible"),"Permitir rechazo explícito")
	var bad=wall.duplicate(true)
	bad.parts[0].script="foreign"
	check(not S.valid(bad),"Rechazar código")
	bad=wall.duplicate(true)
	bad.parts[0].size[1]=-2
	check(not S.valid(bad),"Rechazar medidas negativas")
	bad=wall.duplicate(true)
	bad.parts[0].copies=12
	bad.parts[0].size=[40,40,.24]
	check(not S.valid(bad),"Rechazar geometría fuera del presupuesto")
	bad=wall.duplicate(true)
	bad.parts[0].step=[40,0,0]
	bad.parts[0].copies=12
	check(not S.valid(bad),"Rechazar repetición fuera del área")
	var gate={"kind":"Composición","label":"Pórtico modular","role":"sólido","parts":[
		{"shape":"box","at":[-2,0,0],"size":[.5,3,.5],"color":"#485b70","material":"metal","copies":2,"step":[4,0,0]},
		{"shape":"box","at":[0,3,0],"size":[4.5,.5,.5],"color":"#53677a","material":"metal","copies":1,"step":[0,0,0]},
		{"shape":"cylinder","at":[-2,3.5,0],"size":[.25,.5,.25],"color":"#45defa","material":"energy","copies":2,"step":[4,0,0]}]}
	check(S.valid(gate) and G.boxes(gate).size()==5,"Combinar primitivas, materiales y repetición sin cerrar el hueco")
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(F.create(),"Modelos 3D")
	var app=home.current
	var services=app.services
	services.revision=app.db.revision
	services.level=app.idx
	services.prompt="Genera con Blender un muro de ladrillo rojo"
	services.review(compact.decode.call({"kind":"No compatible","label":"No disponible","role":"adorno","parts":[]}))
	check(services.proposal.is_empty() and services.pid<0,"Rechazo sin ejecutar Blender")
	var wrong=S.DEFAULT.duplicate()
	wrong.kind="Montaña"
	services.review(compact.decode.call(wrong))
	check(services.proposal.is_empty() and services.pid<0,"Rechazar montaña ante solicitud de muro")
	services.review(compact.decode.call(wall))
	check(not services.proposal.is_empty() and services.pid<0,"Revisión de modelo antes de ejecutar")
	if "--generate" in OS.get_cmdline_user_args():
		var count=app.db.data.assets.size()
		services.accept()
		var deadline=Time.get_ticks_msec()+60000
		while services.pid>0 and Time.get_ticks_msec()<deadline:
			OS.delay_msec(25)
			await process_frame
		var key=app.panel.asset_key
		var imported=app.db.data.assets.size()==count+1 and app.db.data.assets.has(key)
		check(imported,"Blender genera e importa el muro")
		if not imported:
			print("DIAGNOSTIC Blender import: ",services.info)
			home.queue_free()
			for i in 6: await process_frame
			quit(1)
			return
		var asset=app.db.data.assets.get(key,{})
		check(asset.get("role")=="sólido" and asset.get("recipe",{}).get("kind")=="Composición" and asset.get("boxes",[])==G.boxes(wall),"Metadatos y colisión importados")
		var bounds=asset.get("dimensions",[0,0,0])
		check(absf(bounds[0]-5)<.05 and absf(bounds[1]-2.5)<.05 and absf(bounds[2]-.24)<.05 and asset.get("faces",0)>100 and asset.get("materials",0)>=2,"GLB con ladrillos, materiales y dimensiones reales")
		var path=ProjectSettings.globalize_path("user://qa/geometry-"+F.M.uid()+".nls")
		check(app.db.save(path) and app.db.open(path) and S.valid(app.db.data.assets.get(key,{}).get("recipe")),"Guardar y reabrir composición en NLS")
	home.queue_free()
	for i in 6: await process_frame
	quit(1 if errors else 0)
