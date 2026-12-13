extends SceneTree
func _init():
	var demo=preload("res://editor/demo.gd").build()
	assert(preload("res://runtime/model.gd").check(demo,true)=="")
	var file=FileAccess.open("res://examples/Bosque.noel",FileAccess.WRITE)
	file.store_string(JSON.stringify(demo,"",false,true))
	file.close()
	quit()
