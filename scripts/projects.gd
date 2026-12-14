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
	var race=preload("res://editor/racing.gd").create()
	# Keep the public demo save namespace across releases. New projects keep their own ID.
	race.racing.save_id="0e88e098e0c4d3a4"
	db.adopt(race)
	var path=out.path_join("NoelRacing.nls")
	if not db.save(path) or not db.open(path):
		printerr(db.error)
		quit(1)
		return
	print("NoelRacing | 3D | ",db.data.levels.size()," circuitos | ",FileAccess.get_sha256(path))
	quit()
