extends SceneTree
var registry=preload("res://ai/tools.gd").new()
var d=preload("res://runtime/model.gd").create("Prueba local")
var request
func _init(): start.call_deferred()
func start():
	var args=OS.get_cmdline_user_args()
	request=preload("res://ai/inference.gd").new()
	root.add_child(request)
	request.executable=args[0]
	request.model=args[1]
	request.config.temperature=0.0
	request.status.connect(func(s):
		print(s)
		if request.phase=="idle": quit(1))
	request.proposal.connect(done)
	request.ask("Añade un cedro en x=7 y z=9. Usa objects.create. Solo una operación.",registry,d,0,"")
func done(plan):
	print("llama.cpp ",JSON.stringify(plan))
	var next=registry.plan(d,0,plan)
	if next.is_empty() or next.levels[0].objects.size()!=1:
		printerr(registry.error)
		quit(1)
		return
	var o=next.levels[0].objects[0]
	quit(0 if o.x==7 and o.z==9 and o.asset=="cedro" else 1)
