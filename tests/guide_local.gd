extends SceneTree
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	var w=home.wizard("3D")
	w.s.ai.executable=args[0]
	w.s.model_path=args[1]
	w.s.ai.config.merge({"temperature":0.0,"threads":6,"gpu":0},true)
	w.idea.text="Quiero un juego de carreras de coches en una ciudad de noche con lluvia y reflejos."
	w.prompt.text="Un deportivo."
	w.ask()
	while w.s.ai.pid>0: await process_frame
	print("Propuesta · ",w.proposal," · ",w.s.ai.usage)
	var ok=w.confirm_plan.visible and w.proposal.template=="Noel Racing" and w.proposal.actor=="coupe"
	if ok:
		w.create(w.proposal)
		for i in 5: await process_frame
		ok=home.current!=null and home.current.area().objects[0].asset=="coupe"
	print("PASS " if ok else "FAIL ","Asistente local en Inicio")
	home.queue_free()
	for i in 8: await process_frame
	quit(0 if ok else 1)
