extends SceneTree
func _init(): run.call_deferred()
var game
func take(label):
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/"+label+".png")
	print("captured ",label)
func run():
	root.content_scale_size=Vector2i(540,960)
	root.size=Vector2i(540,960)
	var d=preload("res://editor/racing.gd").create()
	game=preload("res://runtime/race.gd").new()
	root.add_child(game)
	game.setup(d,"")
	game.drive.path=""
	await take("race-menu")
	game.command("garage")
	await take("garage")
	game.drive.wallet.money=6000
	for i in [6,7,8,9]: game.command("buy/"+str(i))
	await take("paint")
	game.command("tracks")
	await take("tracks")
	for i in 4:
		game.command("track/"+str(i))
		game.drive.speed=19
		game.drive.add_actor("car",-3.9,28,10,true)
		game.drive.add_actor("car",3.9,55,10,false)
		await take("race"+str(i))
	game.command("pause")
	await take("paused")
	game.queue_free()
	for i in 10: await process_frame
	quit()
