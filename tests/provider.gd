extends SceneTree
func _init(): go.call_deferred()
func go():
	var app=load("res://editor/main.tscn").instantiate()
	root.add_child(app)
	var s=app.services
	var proxy=OS.get_environment("HTTPS_PROXY")
	if proxy.begins_with("http://"):
		var addr=proxy.trim_prefix("http://").split(":")
		if addr.size()==2: s.request.set_https_proxy(addr[0],int(addr[1]))
	var entry=s.remote.rogue
	var start=app.db.data.assets.size()
	s.download(entry,ProjectSettings.globalize_path("user://test/"+app.db.data.id+"-"+str(Time.get_ticks_usec())),func(path):s.import_glb(path,entry))
	var until=Time.get_ticks_msec()+60000
	while s.target and Time.get_ticks_msec()<until: await process_frame
	print("Proveedor · ",s.info)
	var ok=app.db.data.assets.size()==start+1 and s.info.contains("caras")
	if ok:
		var key=app.db.data.assets.keys().back()
		app.place(key,Vector2(8,-12))
		ok=app.stage.world.nodes.has(app.selected)
		print("Incorporado ",key, " ",ok)
	quit(0 if ok else 1)
