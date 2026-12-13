extends SceneTree
## Use only bundled templates, with an empty Godot data directory.
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var app=load("res://editor/main.tscn").instantiate()
	root.add_child(app)
	app.navigate("Exportar")
	var service=app.services
	var build=preload("res://exporters/build.gd").new()
	build.templates=args[0]
	if args.size()>5: build.engine=args[5]
	build.java=args[1]
	build.sdk=args[2]
	service.build=build
	service.platform=args[3]
	service.worker=Thread.new()
	var thread=service.worker
	var d=app.db.data.duplicate(true)
	d.name="Bosque portátil"
	var fn=build.build.bind(d,"",args[3],args[4])
	thread.start(fn)
	while service.worker: await process_frame
	print(service.info)
	if not service.output:
		print("\n".join(build.log).right(2400))
		quit(1)
	else: quit()
