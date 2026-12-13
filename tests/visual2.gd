extends SceneTree
func _init(): run.call_deferred()

func capture(title):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var path=OS.get_cmdline_user_args()[0].path_join(title+".png")
	root.get_texture().get_image().save_png(path)
	print("captured ",title)

func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.items=[]
	home.refresh()
	await capture("inicio")
	home.open("res://examples/NoelAdventure.noel")
	var app=home.current
	await capture("editor2")
	app.play_android=true
	app.play()
	await capture("menu2")
	app.game.command("start")
	await capture("juego2")
	app.game.load_area(1)
	app.game.hero.position=Vector2(3880,550)
	await capture("fort")
	app.stop()
	home.open("res://examples/Bosque.noel")
	for i in 65: await process_frame
	await capture("editor3")
	quit()
