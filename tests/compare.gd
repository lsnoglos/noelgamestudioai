extends SceneTree
## Capture the same deterministic view in both versions at the same resolution.
func _init(): run.call_deferred()
func run():
	root.content_scale_size=Vector2i(630,1120)
	root.size=root.content_scale_size
	var d=preload("res://editor/racing.gd").create()
	var game=preload("res://runtime/race.gd").new()
	root.add_child(game)
	game.setup(d,"")
	game.drive.path=""
	for index in [0,2,1,3,-1]:
		game.command("track/"+str(maxi(index,0)))
		if index==-1: game.command("garage")
		game.set_physics_process(false)
		var state=game.drive
		state.distance=120
		state.speed=28
		state.charge=.65
		game.ttl=0
		game.road.time=3.0
		if index>=0:
			state.add_actor("car",-3.9,25,12,true)
			state.add_actor("car",3.9,54,15)
		game.road.frame(0,game.mode)
		game.hud.queue_redraw()
		for t in 10: await process_frame
		await RenderingServer.frame_post_draw
		var file=["ciudad","campo","costa","volcanes","taller"][index]
		var img=root.get_texture().get_image()
		img.save_jpg(OS.get_cmdline_user_args()[0]+"/"+file+".jpg",.94)
		print(file," · ",game.road.cam.position," · ",game.road.cam.fov," · calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," · MiB ",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
		game.set_physics_process(true)
	game.queue_free()
	for i in 5: await process_frame
	quit()
