extends SceneTree
const J=preload("res://runtime/journey.gd")
const DB=preload("res://editor/storage.gd")
const REQUESTS=[
	"En todos los circuitos incorpora turbo, energía del conductor, restaurantes con comercio de alimentos y cinemática, peatones y polvo al saltar.",
	"En todos los circuitos cambia el precio del agua a 12 dólares y la pizza a 80 dólares, la multa por peatones a 350 dólares, la autonomía de energía a 85 por ciento y la recarga del turbo a 14 segundos."
]
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	if args.size()==3 and args[0]=="export":
		await export_web(args[1],args[2])
		return
	var path=args[3].path_join("Copia6.nls")
	if DirAccess.copy_absolute(args[2],path)!=OK: quit(1); return
	var resume=args.size()>4 and args[4]=="resume"
	if resume:
		path=args[3].path_join("Ruta.nls")
		var previous=DB.new()
		if not previous.open(path) or not verify(previous,0): quit(1); return
	for i in range(1 if resume else 0,REQUESTS.size()):
		var home=load("res://editor/home.tscn").instantiate()
		root.add_child(home)
		home.open(path)
		var app=home.current
		var s=app.services
		s.ai.executable=args[0]
		s.model_path=args[1]
		s.ai.config.merge({"temperature":0.0,"tokens":360,"threads":6,"context":4096,"gpu":0},true)
		print("Solicitud · ",REQUESTS[i])
		s.ask(REQUESTS[i])
		while s.ai.pid>0: await process_frame
		print("JSON · ",s.ai.generated)
		print("Consumo · ",s.ai.usage)
		if not s.proposal:
			print("FAIL ",s.agent_log)
			quit(1)
			return
		print("Operaciones · ",JSON.stringify(s.proposal.ops))
		s.accept()
		path=args[3].path_join(["Ruta.nls","Precios.nls"][i])
		var db=DB.new()
		var ok=app.db.save(path) and db.open(path)
		ok=ok and verify(db,i)
		print("PASS" if ok else "FAIL"," Qwen y NLS ",i+1)
		if not ok: quit(1); return
		home.queue_free()
		for f in 6: await process_frame
	await export_web(path,args[3])

func export_web(path,out):
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open(path)
	var app=home.current
	if not app or not verify(app.db,1): quit(1); return
	app.navigate("Exportar")
	var s=app.services
	s.platform="Web"
	s.export_game(out)
	while s.worker: await process_frame
	var ok=s.output!="" and FileAccess.file_exists(s.output)
	for line in s.build.log:
		if "SCRIPT ERROR" in line or "Parse Error" in line:
			print(line)
			ok=false
	print("PASS " if ok else "FAIL ","Exportación Web del NLS editado · ",s.info)
	home.queue_free()
	for frame in 5: await process_frame
	quit(0 if ok else 1)

func verify(db,i):
	var ok=db.data.levels.size()==4 and db.data.memory.back().request==REQUESTS[i]
	for a in db.data.levels:
		var j=J.new()
		j.bind(a)
		var values=[j.menu[0].price,j.menu[4].price,j.enabled.walkers,j.enabled.energy,j.enabled.boost] if j.enabled.size()==7 else []
		print("Estado · ",a.name," ",values)
		ok=ok and values.size()==5 and values==[[10,95,300.0,90.0,18.0],[12,80,350.0,85.0,14.0]][i]
	return ok
