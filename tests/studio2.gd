extends SceneTree
const M=preload("res://runtime/model.gd")
const F=preload("res://editor/platforms.gd")
const DB=preload("res://editor/storage.gd")
var failures=0
var home
var tmp=ProjectSettings.globalize_path("user://qa/"+M.uid())
func _init(): run.call_deferred()
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func finger(pad,i,pt,on=true):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=pt
	e.pressed=on
	pad.feed(e)
func frames(n=2):
	for i in n: await physics_frame
func run():
	DirAccess.make_dir_recursive_absolute(tmp)
	home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	verify(not home.current and home.frame.visible,"Inicio sin demo")
	var db=DB.new()
	var doc=F.create("Prueba",12000)
	db.adopt(doc)
	verify(db.save(tmp+"/inicio.nls") and db.open(tmp+"/inicio.nls") and db.data.levels[0].width==12000,"NLS vacío 2D, ancho independiente")
	db.adopt(M.create("3D"))
	verify(db.save(tmp+"/vacio.nls") and db.open(tmp+"/vacio.nls") and db.data.mode=="3D","NLS vacío 3D")
	verify(db.open("res://examples/Bosque.noel") and db.save(tmp+"/bosque.nls") and db.open(tmp+"/bosque.nls") and db.data.levels[0].objects.size()==469,"Migración NOEL → NLS")
	var bad=ZIPPacker.new()
	bad.open(tmp+"/bad.nls")
	for k in ["../escape","manifest.json","project.json"]:
		bad.start_file(k)
		bad.write_file("{}".to_utf8_buffer())
		bad.close_file()
	bad.close()
	verify(not db.open(tmp+"/bad.nls") and db.data.mode=="3D" and not FileAccess.file_exists(tmp+"/escape"),"Rechazar ruta y conservar el proyecto")
	home.open("res://examples/NoelAdventure.noel")
	var app=home.current
	for k in app.tabs:
		app.navigate(k)
		verify(app.inspector.get_child_count()>1,k)
	app.navigate("Mundos")
	var count=app.area().objects.size()
	app.stage.brush="stone"
	app.stage.tool="Rectángulo"
	app.stage.stroke=[Vector2(320,320),Vector2(384,352)]
	app.stage.finish_stroke()
	verify(app.area().objects.size()==count+6,"Rectángulo de mosaicos")
	app.history(true)
	app.navigate("Capas")
	app.panel.options2.change("add",0)
	verify(app.area().layers.size()==14,"Capa nueva")
	var sky=app.stage.art.layers[0]
	verify(app.stage.art.coord(sky,app.area().objects[0],Vector2(200,0),0).x==app.area().objects[0].x+200,"Parallax del cielo")
	var ops={"ops":[{"tool":"game.lives","value":5},{"tool":"sprite.place","area":1,"asset":"missing","x":10,"y":10}]}
	verify(not app.tools.plan(app.db.data,0,ops) and app.db.data.difficulties[1].lives==3,"Rechazo transaccional")
	app.characters()
	var win=app.get_child(-1)
	win.from_template("frog")
	win.ink.color=Color("dd6633")
	win.tint()
	win.duplicate_frame()
	win.add_layer()
	win.image().set_pixel(12,16,Color.WHITE)
	win.order.text="1,3,2"
	win.assign_clip()
	win.set_role("patrulla")
	win.defaults.hp=78
	win.defaults.damage=9
	win.label.text="Sapo naranja"
	win.store()
	var key=win.key
	verify(app.db.data.assets.has(key) and app.db.data.assets[key].clips.reposo==[0,2,1],"Character Studio · plantilla, tintado, fotogramas y guardado")
	app.stage.snap=false
	app.stage._drop_data(app.stage.screen(Vector2(840,570)),key)
	var id=app.selected
	verify(app.obj().asset==key and app.obj().components.hp==78,"Arrastre con comportamiento")
	var share=preload("res://editor/shelf.gd")
	var old=share.paths()
	var shared=share.share(app,key)
	var names=share.paths().filter(func(file):return file not in old)
	verify(shared and names.size()==1 and share.include(app,names[0]),"Biblioteca compartida · importar plantilla propia")
	if names.size()==1: DirAccess.remove_absolute(ProjectSettings.globalize_path(share.PATH+names[0]))
	app.write_project(tmp+"/juego.nls")
	app.duplicate_selected()
	app.stage.many=[id,app.selected]
	app.stage.group_selection(true)
	app.stage.copy_objects()
	app.stage.focus=Vector2(752,350)
	app.stage.paste_objects()
	verify(app.area().objects.size()==count+4 and app.obj().get("group","") and app.obj().id!=id,"Agrupación y portapapeles")
	app.history(true)
	app.autosave()
	verify(db.open(app.db.recover_path()) and db.data.levels[0].objects.size()==count+2,"Recuperación de recursos locales")
	app.write_project(tmp+"/juego.nls")
	verify(db.open(tmp+"/juego.nls.bak") and db.data.levels[0].objects.size()==count+1,"Respaldo anterior")
	home.open(tmp+"/juego.nls")
	app=home.current
	verify(app.stage.focus.is_equal_approx(Vector2(752,350)),"Recuperar cámara")
	var before=JSON.stringify(app.db.data)
	app.play_android=true
	app.play()
	var g=app.game
	verify(g.mode=="menu" and g.hud.pad.touch and g.art.error=="","Vista Android y PNG portátil")
	g.command("start")
	await frames(8)
	var pad=g.hud.pad
	var enemy=g.actors[id]
	verify(enemy.p.x!=enemy.o.x and enemy.hp==78 and enemy.o.components.damage==9,"Enemigo personalizado patrulla")
	verify(g.hero.is_on_floor() and g.audio.bg.playing,"Colisión de suelo y música")
	finger(pad,0,Vector2(10,200))
	var drag=InputEventScreenDrag.new()
	drag.position=Vector2(112,200)
	drag.index=0
	pad.feed(drag)
	finger(pad,1,pad.action_at("jump"))
	finger(pad,2,pad.action_at("fire"))
	await frames(4)
	verify(g.hero.velocity.x>0 and g.hero.velocity.y<0 and g.shots.size()>0 and pad.fingers.size()==3,"Tres dedos · movimiento, salto y pulso")
	pad.reset()
	g.command("pause")
	verify(g.mode=="paused","Pausa")
	g.command("resume")
	var shield=g.d.levels[1].objects.filter(func(o):return o.role=="escudo")[0]
	g.state.pickup(shield)
	g.hurt(25)
	verify(g.health==100 and g.state.powers.escudo.hits==2,"Poder defensivo")
	g.state.tick(21)
	g.hurt(25)
	verify(g.health==75 and not g.state.powers.has("escudo"),"Caducidad y daño")
	g.state.event("recoger")
	verify(g.state.score==10,"Regla de puntos")
	g.state.checkpoint=Vector2(320,500)
	g.hurt(1,true)
	verify(g.hero.position==g.state.checkpoint and g.lives==2,"Punto de control y vidas")
	g.hurt(1,true)
	g.hurt(1,true)
	verify(g.mode=="lose","Game Over")
	g.command("restart")
	verify(g.mode=="play" and g.state.powers.is_empty() and g.state.score==0 and g.lives==3 and g.health==100,"Reinicio limpio")
	app.stop()
	verify(before==JSON.stringify(app.db.data),"Aislamiento del simulador")
	home.queue_free()
	for i in 12:
		OS.delay_msec(15)
		await physics_frame
	print("Fallos: ",failures)
	quit(int(failures>0))
