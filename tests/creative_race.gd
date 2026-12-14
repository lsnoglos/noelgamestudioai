extends SceneTree
const F=preload("res://editor/racing.gd")
const DB=preload("res://editor/storage.gd")
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open(args[2])
	var app=home.current
	var s=app.services
	s.ai.executable=args[0]
	s.model_path=args[1]
	s.ai.config.merge({"temperature":0.0,"tokens":520,"threads":6,"context":4096,"gpu":0},true)
	var prompt="Añade un circuito costero de 3200 metros, aumenta el tráfico a 1.6, coloca cuatro cedros, crea un automóvil conducible Cometa GT de 165 km/h y permite mejorar su velocidad en el taller con un precio base de 90."
	print("Solicitud · ",prompt)
	s.ask(prompt)
	while s.ai.pid>0: await process_frame
	print("JSON generado · ",s.ai.generated)
	if not s.proposal:
		print("FAIL ",s.agent_log)
		quit(1)
		return
	s.accept()
	var file=ProjectSettings.globalize_path("user://qa/"+app.db.data.id+"-carrera.nls")
	DirAccess.make_dir_recursive_absolute(file.get_base_dir())
	var db=DB.new()
	var ok=app.db.save(file) and db.open(file)
	if ok:
		var a=db.data.levels.back()
		var car=F.Road.player(a)
		print("Estado · ",a.course," ",car.asset," ",car.components.top," · ",db.data.racing.price)
		ok=db.data.levels.size()==5 and a.course.biome=="Costa" and a.course.length==3200 and is_equal_approx(a.course.traffic,1.6) and car.asset=="coupe" and car.components.top==165 and a.objects.slice(-4).all(func(item):return item.asset=="cedro") and db.data.racing.price==90 and db.data.memory.back().request==prompt
		app.history(true)
		ok=ok and app.db.data.levels.size()==4
	print("PASS " if ok else "FAIL ","Plan de Qwen · confirmación, reapertura NLS, memoria y deshacer")
	quit(0 if ok else 1)
