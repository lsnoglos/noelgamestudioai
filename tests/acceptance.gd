extends SceneTree
const Model=preload("res://runtime/model.gd")
const Store=preload("res://editor/storage.gd")
const Library=preload("res://runtime/library.gd")
const Build=preload("res://exporters/build.gd")
var failed=0
var temp=ProjectSettings.globalize_path("user://qa/"+Model.uid())
var app
var game

func _init(): run.call_deferred()

func verify(ok,title):
	if not ok: failed+=1
	print("PASS " if ok else "FAIL ",title)

func frames(n):
	for i in n: await physics_frame

func keyboard(code,on):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=on
	game._input(e)

func touch(i,pos,on=true):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=pos
	e.pressed=on
	game.hud.pad.feed(e)

func finger(i,point):
	var e=InputEventScreenDrag.new()
	e.index=i
	e.position=point
	e.relative=Vector2(21,5)
	game.hud.pad.feed(e)

func mouse(pos,pressed):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=pos
	e.pressed=pressed
	app.stage._gui_input(e)

func drag(start,end):
	mouse(start,true)
	var e=InputEventMouseMotion.new()
	e.relative=end-start
	e.position=end
	app.stage._gui_input(e)
	mouse(end,false)

func run():
	var p=temp.path_join("inicio.noel")
	var db=Store.new()
	db.adopt(Model.create("Proyecto de control"))
	var area=db.data.levels[0]
	area.objects.append(Model.instance("cedro",db.data.assets.cedro,0,0))
	var tree_id=area.objects[0].id
	var saved=db.save(p)
	var db2=Store.new()
	verify(saved and db2.open(p) and db2.data.levels[0].objects[0].id==tree_id,"01 Crear, guardar y reabrir")
	var bank=Library.new()
	var node=bank.decode("res://assets/rogue_hooded.glb")
	verify(node and bank.metadata.textures>0 and bank.metadata.faces>0,"02 GLB texturizado")
	node.free()
	app=load("res://editor/main.tscn").instantiate()
	root.add_child(app)
	await frames(3)
	for k in app.NAV:
		app.navigate(k)
		await process_frame
		verify(app.inspector.get_child_count()>1,"Panel · "+k)
	app.navigate("Propiedades")
	verify(app.palette.get_child_count()==18,"Biblioteca local")
	app.db.adopt(db2.data,p)
	app.refresh()
	app.place("cedro",Vector2(4,4))
	var tree_nodes=app.stage.world.nodes
	var first=tree_nodes[tree_id].find_children("*","MeshInstance3D",true,false)[0]
	var second=tree_nodes[app.selected].find_children("*","MeshInstance3D",true,false)[0]
	verify(first.mesh==second.mesh and app.selected!=tree_id,"04 Dos instancias comparten una malla")
	app.stage.set_view("2D")
	drag(app.stage.project(Vector2.ZERO),app.stage.project(Vector2(-3,2)))
	await frames(2)
	verify(app.stage.world.nodes[tree_id].position.is_equal_approx(Vector3(-3,0,2)),"05 Arrastre de mapa a 3D")
	app.stage.set_view("3D")
	await frames(2)
	var cam=app.stage.cam
	var pos=cam.unproject_position(Vector3(-3,1,2))
	var target=cam.unproject_position(Vector3(1,1,0))
	drag(pos,target)
	await frames(2)
	app.stage.set_view("2D")
	var moved=Model.locate(app.area(),tree_id)
	verify(abs(moved.x-1)<.55 and abs(moved.z)<.55,"05 Arrastre 3D a mapa · "+str([moved.x,moved.z]))
	app.history(true)
	verify(Model.locate(app.area(),tree_id).x==-3,"Deshacer")
	app.history(false)
	var old=JSON.stringify(app.db.data)
	var invalid={"ops":[{"tool":"objects.create","asset":"cedro","x":7,"z":8},{"tool":"os.execute","command":"no"}]}
	verify(app.tools.plan(app.db.data,0,invalid).is_empty() and old==JSON.stringify(app.db.data),"20 Rechazar transacción completa")
	verify(app.db.save(p) and app.db.save(p+".auto",true),"20 Respaldo y autoguardado")
	var corrupt=FileAccess.open(p,FileAccess.WRITE)
	corrupt.store_string("{")
	corrupt.close()
	verify(not db2.open(p) and db2.open(p+".bak") and db2.open(p+".auto"),"20 Recuperar ante corrupción")
	if OS.get_cmdline_user_args().size():
		var assets=app.db.data.assets.size()
		app.services.import_glb(OS.get_cmdline_user_args()[0])
		var key=app.db.data.assets.keys().back()
		app.place(key,Vector2(-9,-4))
		verify(app.db.data.assets.size()==assets+1 and app.stage.world.nodes.has(app.selected) and app.db.save(temp.path_join("foto/objeto.noel")) and FileAccess.file_exists(Library.resolve(app.db.data.assets[key],app.db.root)),"07 Importar reconstrucción, instanciar y guardar portátil")
	app.db.adopt(Model.read("res://examples/Bosque.noel"))
	app.stage.set_view("3D")
	app.refresh()
	var before=JSON.stringify(app.db.data)
	app.play()
	game=app.game
	await frames(4)
	verify(game.world.area.river and game.world.area.road and not game.world.missing and game.world.terrain.get_child_count()>6,"06 Terreno, camino, cauce y bosque")
	verify(game.mode=="menu" and game.hud.diff.item_count==3,"15 Menú y dificultad")
	game.hud.diff.select(0)
	game.hud.body.get_child(-1).pressed.emit()
	await frames(6)
	verify(game.mode=="play" and game.lives==4 and game.audio.bg.playing,"13/15 Nueva partida y música")
	game.command("pause")
	verify(game.mode=="paused","15 Pausa")
	game.command("resume")
	keyboard(KEY_W,true)
	await frames(10)
	var anim=Library.animator(game.hero)
	verify(anim and anim.current_animation=="Walking_A" and game.hero.position.z<18,"08/14 Teclado y movimiento esquelético")
	keyboard(KEY_W,false)
	keyboard(KEY_SPACE,true)
	await frames(4)
	keyboard(KEY_SPACE,false)
	verify(game.hero.position.y>.1,"14 Salto")
	var pad=game.hud.pad
	touch(0,pad.size*Vector2(.15,.65))
	finger(0,pad.size*Vector2(.15,.37))
	touch(1,pad.size*Vector2(.59,.49))
	finger(1,pad.size*Vector2(.65,.49))
	touch(2,pad.action_at("fire"))
	verify(pad.axis().length()>.2 and pad.look.length()>0 and pad.held.get("fire",false),"14 Movimiento, cámara y acción multitáctil")
	pad.reset()
	await frames(56)
	var foe=game.enemies[0]
	verify(foe.state=="persecución" and foe.body.position.z>6,"09 Detectar y perseguir")
	game.hero.position=foe.body.position+Vector3(0,0,1.3)
	await frames(4)
	verify(game.health<game.difficulty.health and foe.state=="ataque","09 Ataque y daño")
	var click=InputEventMouseButton.new()
	click.pressed=true
	click.button_index=MOUSE_BUTTON_LEFT
	game._input(click)
	await frames(35)
	click.pressed=false
	game._input(click)
	verify(foe.hp<=0 and game.score>0 and foe.state=="muerte","10 Ratón, disparo de pulso, muerte y puntuación")
	for i in 4:
		game.immune=0
		game.damage(999)
	verify(game.mode=="lose" and game.lives==0,"10/15 Vidas y derrota")
	game.command("restart")
	await frames(3)
	for area_index in 2:
		for item in game.items.duplicate():
			if item.obj.role=="colección":
				game.hero.position=item.body.position
				game.interact()
		verify(game.collected.size()==2-area_index,"16 Inventario del área "+str(area_index))
		var portal=game.items.filter(func(i):return i.obj.role=="salida")[0]
		game.hero.position=portal.body.position
		game.interact()
		await frames(2)
		if not area_index: verify(game.index==1 and game.world.area.name=="La arboleda","16 Cambio de área")
	verify(game.mode=="win","15 Victoria")
	var sound=game.audio.play("premio")
	verify(sound.playing and sound.stream.get_length()>.1,"13 Efecto reproducido por AudioStreamPlayer")
	app.stop()
	verify(before==JSON.stringify(app.db.data),"Simulación aislada")
	var builder=Build.new()
	var prepared=builder.stage(app.db.data,"","Windows")
	var packaged=Model.read(builder.work.path_join("game.noel"))
	verify(prepared and not packaged.has("memory") and not packaged.has("history") and not packaged.assets.has("knight") and not DirAccess.dir_exists_absolute(builder.work+"/editor"),"19 Aislamiento de datos")
	builder.cancel()
	verify(builder.cancelled and not builder.execute("invalid",[]),"20 Cancelación")
	app.queue_free()
	await frames(10)
	print("Fallos: ",failed)
	quit(1 if failed else 0)
