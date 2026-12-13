extends SceneTree
func _init():
	var out=OS.get_cmdline_user_args()[0]
	var db=preload("res://editor/storage.gd").new()
	for name in ["Bosque","NoelAdventure"]:
		var original="res://examples/"+name+".noel"
		if not FileAccess.file_exists(original): continue
		var target=out.path_join(name+".nls")
		if not db.open(original) or not db.save(target) or not db.open(target):
			printerr(name," · ",db.error)
			quit(1)
			return
		print(name," | ",db.data.mode," | ",db.data.assets.size()," recursos | ",FileAccess.get_sha256(target))
	quit()
