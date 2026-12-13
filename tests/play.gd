extends SceneTree
func _init(): run.call_deferred()
func run():
	var data=preload("res://runtime/model.gd").read("res://examples/Bosque.noel")
	var game=preload("res://runtime/game.gd").new()
	root.add_child(game)
	game.setup(data,"")
	print("menu ",game.mode," nodes ",game.world.nodes.size()," missing ",game.world.missing)
	game.command("start")
	for i in 24: await physics_frame
	print(game.hero.position,game.enemies[0].state)
	game.queue_free()
	for i in 10: await physics_frame
	quit()
