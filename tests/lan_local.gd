extends SceneTree
const Policy=preload("res://runtime/lan_config.gd")
const PROMPT="Activa el multijugador LAN en Noel Racing para un máximo de cuatro jugadores con descubrimiento automático de partidas."
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var path=args[3].path_join("Copia7.nls")
	if DirAccess.copy_absolute(args[2],path)!=OK: quit(1); return
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open(path)
	var app=home.current
	var s=app.services
	s.ai.executable=args[0]
	s.model_path=args[1]
	s.ai.config.merge({"temperature":0.0,"tokens":96,"threads":6,"context":4096,"gpu":0},true)
	print("Solicitud · ",PROMPT)
	s.ask(PROMPT)
	while s.ai.pid>0: await process_frame
	print("JSON · ",s.ai.generated)
	print("Consumo · ",s.ai.usage)
	if not s.proposal: print("FAIL ",s.agent_log); quit(1); return
	print("Operaciones · ",JSON.stringify(s.proposal.ops))
	s.accept()
	path=args[3].path_join("NoelRacing-LAN-Qwen3.nls")
	var ok=app.db.save(path)
	app.history(true)
	ok=ok and not Policy.enabled(app.db.data)
	home.open(path)
	app=home.current
	app.navigate("Multijugador")
	var d=app.db.data
	ok=ok and Policy.enabled(d) and d.lan.players==4 and d.lan.discovery and d.memory.back().request==PROMPT
	print("PASS " if ok else "FAIL ","Deshacer y reabrir · ",d.get("lan"))
	home.queue_free()
	for i in 6: await process_frame
	quit(0 if ok else 1)
