extends SceneTree
var app
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	app=load("res://editor/main.tscn").instantiate()
	root.add_child(app)
	var s=app.services
	s.ai.executable=args[0]
	s.model_path=args[1]
	s.ai.config.temperature=0.0
	app.navigate("Asistente IA")
	var n=app.area().objects.size()
	s.ask("Decora la entrada del bosque con dos árboles distintos a ambos lados del camino, un cedro en (-4, 14) y un roble en (4, 14). Usa solo recursos existentes.")
	while s.ai.pid>0: await process_frame
	print(s.agent_log," · ",s.ai.generated.left(360))
	if s.proposal.is_empty():
		quit(1)
		return
	s.accept()
	var changed=app.area().objects.slice(n)
	var file=ProjectSettings.globalize_path("user://test/"+app.db.data.id+"-"+str(Time.get_ticks_usec())+".noel")
	var db=preload("res://editor/storage.gd").new()
	var ok=changed.size()==2 and app.db.save(file) and db.open(file) and db.data.memory.size()>0
	var expected={"roble":4,"cedro":-4}
	for o in changed:
		ok=ok and expected.get(o.asset)==o.x and o.z==14 and app.stage.world.nodes.has(o.id) and db.data.levels[0].objects.any(func(i):return i.id==o.id)
		expected.erase(o.asset)
	app.history(true)
	print("Plan aplicado, visible en escena y releído · ",ok," · deshacer · ",app.area().objects.size()==n)
	quit(0 if ok and expected.is_empty() and app.area().objects.size()==n else 1)
