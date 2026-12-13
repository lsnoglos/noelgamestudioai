extends SceneTree
const Setup=preload("res://editor/character3.gd")
const M=preload("res://runtime/model.gd")
func _init(): run.call_deferred()
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	var doc=M.read("res://examples/Bosque.noel")
	var db=preload("res://editor/storage.gd").new()
	db.adopt(doc)
	var path=ProjectSettings.globalize_path("user://qa/"+M.uid()+".nls")
	if not db.save(path):
		printerr(db.error)
		quit(1)
		return
	home.open(path)
	var app=home.current
	app.navigate("Recursos 3D")
	app.navigate("Personajes")
	var selected=app.area().objects.filter(func(o):return o.role=="jugador")[0]
	app.select(selected.id)
	var node=app.stage.world.nodes[selected.id]
	var info=Setup.scan(node)
	print("Informe ",info.error," · ",info.get("count")," huesos · ",info.get("weighted")," vértices con pesos")
	var next=app.db.data.duplicate(true)
	var obj=M.locate(next.levels[0],selected.id)
	app.tools.root=app.db.root
	var proposal={"ops":[{"tool":"characters.auto_setup","id":selected.id,"profile":"Protagonista","height":1.9}]}
	var plan=app.tools.plan(app.db.data,0,proposal)
	if not plan or M.locate(plan.levels[0],selected.id).components.height!=1.9:
		printerr(app.tools.error)
		quit(1)
		return
	var problem=Setup.apply(obj,"Protagonista",info,1.9)
	if problem:
		printerr(problem)
		quit(1)
		return
	app.commit(next,"Preparación 3D")
	app.play()
	app.game.command("start")
	await physics_frame
	var ok=app.game.hero.get_child(0).shape.height>1.89 and app.game.player.animations.walk
	app.stop()
	app.place("roca",Vector2(3,5))
	var static_report=Setup.scan(app.stage.world.nodes[app.selected])
	print("Malla estática · ",static_report.error)
	home.queue_free()
	for i in 12: await process_frame
	quit(0 if ok and static_report.error else 1)
