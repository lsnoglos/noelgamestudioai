extends SceneTree
const F=preload("res://editor/racing.gd")
const C=preload("res://runtime/capsules.gd")
const Q=preload("res://runtime/quality.gd")
var n=0
func test(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: n+=1
func _init(): run.call_deferred()
func run():
	var d=F.create()
	for k in Q.OPTIONS:
		Q.profile(d.graphics,k)
		test(not F.M.check(d,true) and Q.renderer(d,"Web")=="gl_compatibility",k)
	test(Q.renderer(d,"Windows")=="forward_plus" and Q.renderer(d,"Android")=="mobile","Destino avanzado")
	Q.profile(d.graphics,"Equilibrado")
	C.install(d,d.levels[0],"rain")
	C.install(d,d.levels[0],"cycle",90)
	var r=preload("res://runtime/race.gd").new()
	root.add_child(r)
	r.setup(d,"")
	r.drive.path=""
	r.command("start")
	var rig=r.road.rig
	var hour=rig.hour
	rig._process(1.0)
	test(rig.hour>hour and rig.rain and rig.env.sky.sky_material is PanoramaSkyMaterial and rig.sun.shadow_enabled,"Cielo, sombras, lluvia y ciclo")
	test(r.road.road.material_override is ShaderMaterial and not rig.env.ssr_enabled,"Material del camino y alternativa a SSR")
	r.queue_free()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(d,"Gráficos")
	var app=home.current
	app.select(app.area().objects[1].id)
	app.navigate("Gráficos")
	var p=app.panel.graphics_panel
	p.image(ProjectSettings.globalize_path("res://assets/skies.png"))
	var key=app.obj().pbr.albedo_map
	app.db.data.graphics.maps[key].license="CC0-1.0"
	p.material("metallic",.76)
	var path=ProjectSettings.globalize_path("user://qa/"+d.id+".nls")
	test(app.db.save(path) and app.db.open(path) and app.obj().pbr.albedo_map==key,"PBR en NLS")
	var build=preload("res://exporters/build.gd").new()
	test(build.stage(app.db.data,app.db.root,"Web") and FileAccess.file_exists(build.work.path_join("resources/"+key+".png.bytes")),"Mapa en proyecto exportado")
	app.db.data.graphics.exposure=-12
	test(F.M.check(app.db.data)!="","Rechazar exposición inválida")
	home.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await process_frame
	quit(1 if n else 0)
