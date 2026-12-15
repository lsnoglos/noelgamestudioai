extends SceneTree
const Factory=preload("res://editor/combat_arena.gd")
const Field=preload("res://runtime/combat_field.gd")
const Policy=preload("res://runtime/lan_config.gd")
const Game=preload("res://runtime/game.gd")
const C=preload("res://runtime/capsules.gd")
var failures=0
var views=[]
func _init(): run.call_deferred()
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func until(fn,ms=5000):
	var end=Time.get_ticks_msec()+ms
	while not fn.call() and Time.get_ticks_msec()<end:
		OS.delay_msec(12)
		await process_frame
	return fn.call()
func instance(doc):
	var view=SubViewport.new()
	view.own_world_3d=true
	view.size=Vector2i(800,480)
	root.add_child(view)
	views.append(view)
	var g=Game.new()
	view.add_child(g)
	g.setup(doc,"",0,true)
	return g
func finish():
	for view in views: view.queue_free()
	for i in 12: await process_frame
	quit(1 if failures else 0)
func run():
	var doc=Factory.create()
	check(Factory.M.check(doc,true)=="" and Policy.enabled(doc),"Arena editable válida")
	if failures: await finish(); return
	var a=doc.levels[0]
	C.tune(a,"arena","respawn",2)
	C.install(doc,a,"shield",10)
	C.tune(a,"arsenal","power",80)
	var host=instance(doc)
	var guest=instance(doc)
	check(host.net!=null and guest.net!=null,"Adaptador FPS instalado")
	if failures: await finish(); return
	host.command("lan/open")
	guest.command("lan/open")
	var h=host.net.room
	var g=guest.net.room
	check(h.open_host("Azul") and g.connect_to("Rojo","127.0.0.1") and await until(func():return g.phase=="lobby"),"Sala y conexión real ENet")
	if failures: await finish(); return
	g.send("ready",true)
	h.send("ready",true)
	check(await until(h.can_start),"Ambos listos")
	if failures: await finish(); return
	h.send("begin")
	check(await until(func():return host.net.field!=null and guest.net.field!=null),"Partida iniciada en dos mundos")
	if failures: await finish(); return
	var field=host.net.field
	var peer=g.me
	var remote=field.actors[peer]
	var start=remote.body.position
	guest.hud.pad.held["right"]=true
	check(await until(func():return remote.body.position.distance_to(start)>1),"Movimiento del invitado validado por anfitrión")
	guest.hud.pad.held.clear()
	check(await until(func():return guest.hero.position.distance_to(remote.body.position)<.6),"Posición sincronizada")
	check(not h.valid_input(9,Vector2(2,0),Vector2.ZERO,0),"Rechazar movimiento fuera de rango")
	# Return to clear test coordinates, then fire from the actual guest controller.
	remote.body.position=remote.start
	remote.body.velocity=Vector3.ZERO
	field.actors[1].body.position=field.actors[1].start
	field.actors[1].protect=0
	remote.protect=0
	guest.net.aim=Vector2.ZERO
	guest.hud.pad.held["fire"]=true
	check(await until(func():return field.actors[1].deaths>=1),"Disparos reales y baja resuelta por anfitrión")
	guest.hud.pad.held.clear()
	check(await until(func():return guest.net.field.actors[1].deaths>=1 and guest.net.field.actors[peer].kills>=1),"Escudo, bajas y clasificación sincronizados")
	check(await until(func():return field.actors[1].dead<=0 and field.actors[1].health==100,4000),"Reaparición y recuperación de salud")
	guest.net.leave()
	check(await until(func():return not remote.active and field.complete),"Desconexión y final de partida")
	host.net.leave()
	check(host.mode=="menu" and not host.net.active,"Regreso a modo individual")
	var store=preload("res://editor/storage.gd").new()
	store.adopt(doc)
	var path=ProjectSettings.globalize_path("user://qa/combat-lan-"+Factory.M.uid()+".nls")
	check(store.save(path) and store.open(path) and Policy.enabled(store.data),"Guardar y reabrir arena LAN")
	for platform in ["Windows","Android","Web"]:
		var build=preload("res://exporters/build.gd").new()
		var ok=build.stage(store.data,store.root,platform,"org.noel.combat")
		check(ok,"Preparar exportación "+platform+" · "+build.error)
		if ok:
			var packaged=Factory.M.read(build.work.path_join("game.noel"))
			check(Policy.enabled(packaged)==(platform!="Web"),"Política de red "+platform)
			check(Field.fingerprint(packaged,build.work)==Field.fingerprint(store.data,store.root),"Identidad compatible "+platform)
			if platform=="Android":
				var config=ConfigFile.new()
				check(config.load(build.work.path_join("export_presets.cfg"))==OK and config.get_value("preset.0.options","permissions/internet",false),"Permiso de red Android")
	await finish()
