extends SceneTree
func _init():
	var args=OS.get_cmdline_user_args()
	if args.size()<2:
		printerr("Uso: -- Windows|Android|Linux|Web carpeta [proyecto.noel]")
		quit(2)
		return
	var path=args[2] if args.size()>2 else "res://examples/Bosque.noel"
	var d=preload("res://runtime/model.gd").read(path)
	var exporter=preload("res://exporters/build.gd").new()
	var ok=exporter.build(d,path.get_base_dir(),args[0],args[1])
	for line in exporter.log: print(line)
	print("Proyecto temporal: ",exporter.work)
	quit(0 if ok else 1)
