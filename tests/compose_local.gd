extends SceneTree
const F=preload("res://editor/racing.gd")
const DB=preload("res://editor/storage.gd")
const C=preload("res://runtime/capsules.gd")
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open(args[2])
	var app=home.current
	app.switch_level(1)
	var s=app.services
	s.ai.executable=args[0]
	s.model_path=args[1]
	s.ai.config.merge({"temperature":0.0,"tokens":360,"threads":6,"context":4096,"gpu":0},true)
	var prompt="Convierte este circuito en una ciudad nocturna lluviosa, incorpora reflejos, edificios detallados, tráfico y un automóvil deportivo rojo"
	print("Solicitud · ",prompt)
	print("Antes · ",app.area().course.biome," ",F.Road.player(app.area()).asset," ",app.area().objects.size())
	s.ask(prompt)
	while s.ai.pid>0: await process_frame
	print("JSON generado · ",s.ai.generated)
	print("Consumo · ",s.ai.usage)
	if not s.proposal:
		print("FAIL ",s.agent_log)
		quit(1)
		return
	print("Operaciones · ",JSON.stringify(s.proposal.ops))
	s.accept()
	var db=DB.new()
	var ok=app.db.save(args[3]) and db.open(args[3])
	if ok:
		var a=db.data.levels[1]
		var car=F.Road.player(a)
		print("Estado · ",a.course," ",car.asset," ",car.paint," ",a.objects.size()," ",a.capsules.map(func(e):return [e.key,e.value]))
		var hour=C.read(a,"light",12)
		ok=a.course.biome=="Ciudad" and car.asset=="coupe" and car.paint=="#d91b27" and (hour>=19 or hour<=5) and C.read(a,"rain",0)>0 and C.read(a,"reflections",0)>0 and a.objects.any(func(o):return o.get("generator")=="city") and C.find(a,"traffic")>=0 and db.data.memory.back().request==prompt
		app.history(true)
		ok=ok and app.area().course.biome=="Campo" and F.Road.player(app.area()).asset=="classic"
	print("PASS " if ok else "FAIL ","Qwen · edición, memoria, reapertura NLS y deshacer")
	home.queue_free()
	for i in 6: await process_frame
	quit(0 if ok else 1)
