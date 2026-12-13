extends SceneTree
func _init():
	var d=preload("res://editor/platforms.gd").adventure()
	var reason=preload("res://runtime/model.gd").check(d,true)
	if reason:
		printerr(reason)
		quit(1)
		return
	var f=FileAccess.open("res://examples/NoelAdventure.noel",FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	print(d.assets.size()," fichas · ",d.levels.map(func(a):return a.objects.size()))
	quit()
