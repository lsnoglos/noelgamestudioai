extends SceneTree
func _init():
	var args=OS.get_cmdline_user_args()
	if args.size()<2:
		printerr("Uso: -- Windows|Android|Linux|Web carpeta [proyecto.nls]")
		quit(2)
		return
	var path=args[2] if args.size()>2 else "res://examples/Bosque.noel"
	var db=preload("res://editor/storage.gd").new()
	if not db.open(path):
		printerr(db.error)
		quit(1)
		return
	var exporter=preload("res://exporters/build.gd").new()
	var ok=exporter.build(db.data,db.root,args[0],args[1],"org.noel.adventure" if db.data.mode=="2D" else ("org.noel.racing" if db.data.has("racing") else "org.noel.bosque"))
	for line in exporter.log: print(line)
	print("Proyecto temporal: ",exporter.work)
	quit(0 if ok else 1)
