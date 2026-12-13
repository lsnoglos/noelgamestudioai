extends SceneTree
var app
var s
func _init(): run.call_deferred()
func ask(text):
	print(text)
	s.ask(text)
	while s.ai.pid>0: await process_frame
	print("OUTPUT ",s.ai.generated)
	if not s.proposal:
		print("Rejected ",s.agent_log," ",s.info)
		return false
	s.accept()
	return true

func run():
	var args=OS.get_cmdline_user_args()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(preload("res://editor/platforms.gd").create("Aventura local"),"Asistente IA")
	app=home.current
	s=app.services
	s.ai.executable=args[0]
	s.model_path=args[1]
	s.ai.config.temperature=0.0
	s.ai.config.tokens=850
	s.ai.config.threads=6
	var ok=await ask("Crea un videojuego de plataformas con un bosque y una fortaleza. Quiero un personaje con tres vidas que pueda caminar, correr, saltar sobre enemigos y recoger monedas. En el bosque debe haber plataformas, árboles, nubes y enemigos. En la segunda área añade trampas, escudos, arma de pulso y un monstruo final. Cuando gane, permite continuar con mayor dificultad. Incorpora música, sonidos y controles táctiles.")
	if not ok or app.db.data.levels.size()!=2:
		quit(1)
		return
	app.switch_level(1)
	var requests=2
	if not app.area().objects.any(func(o):return o.role=="pulso"):
		print("Revisión de escenario · el modelo omitió el pulso en la segunda área")
		if not await ask("En el área 2 añade el poder de pulso solar (magic) en x=1300, y=564."):
			quit(1)
			return
		requests+=1
	if not app.area().objects.any(func(o):return o.role=="trampa"):
		if not await ask("Añade una trampa de espinas en el área 2, x=720, y=576."):
			quit(1)
			return
		requests+=1
	var original=app.area().objects.size()
	print("Estado inicial · ",app.db.data.difficulties[1].lives," vidas, ",app.db.data.levels.map(func(a):return a.name)," · ",app.db.data.progression)
	var before=app.area().objects.filter(func(o):return o.role=="jefe")
	ok=await ask("En la segunda área añade un enemigo volador nuevo, aumenta el número de vidas iniciales a cinco y coloca un escudo antes del jefe.")
	var file=ProjectSettings.globalize_path("user://qa/"+app.db.data.id+".nls")
	var store=preload("res://editor/storage.gd").new()
	ok=ok and app.db.save(file) and store.open(file)
	if ok:
		var a=store.data.levels[1]
		var extra=a.objects.slice(original)
		ok=before.size()==1 and a.objects.any(func(o):return o.role=="trampa") and a.objects.any(func(o):return o.role=="pulso") and extra.any(func(o):return o.role=="volador") and extra.any(func(o):return o.role=="escudo" and o.x<before[0].x) and store.data.difficulties[1].lives==5 and store.data.memory.size()==requests
		app.history(true)
		ok=ok and app.area().objects.size()==original
	print("Validación semántica, planes confirmados, NLS y deshacer · ",ok)
	quit(0 if ok else 1)
