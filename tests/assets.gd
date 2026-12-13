extends SceneTree
func _init():
	var bank=preload("res://runtime/library.gd").new()
	for path in ["res://assets/rogue_hooded.glb","res://assets/cedro.glb"]+Array(OS.get_cmdline_user_args()):
		var asset=bank.decode(path)
		if not asset:
			printerr(bank.error,path)
			quit(1)
			return
		print(path," ",bank.metadata)
		asset.free()
	quit()
