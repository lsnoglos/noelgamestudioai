extends SceneTree
func _init(): go.call_deferred()
func go():
	var app=load("res://editor/main.tscn").instantiate()
	root.add_child(app)
	var s=app.services
	var proxy=OS.get_environment("HTTPS_PROXY").trim_prefix("http://").split(":")
	if proxy.size()==2: s.request.set_https_proxy(proxy[0],int(proxy[1]))
	var folder=ProjectSettings.globalize_path("user://qa/"+preload("res://runtime/model.gd").uid())
	DirAccess.make_dir_recursive_absolute(folder)
	var e=s.remote.rogue
	var source=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ)
	var tmp=FileAccess.open(folder.path_join(e.file)+".part",FileAccess.WRITE)
	tmp.store_buffer(source.get_buffer(65536))
	tmp.close()
	var success=[false]
	s.download(e,folder,func(file):success[0]=FileAccess.get_sha256(file)==e.sha256)
	while s.target: await process_frame
	print("Descarga parcial existente · ",s.offset," bytes · SHA correcto ",success[0]," · ",s.info)
	quit(0 if success[0] else 1)
