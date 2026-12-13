extends SceneTree
func _init(): run.call_deferred()

func capture(title):
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	var path=OS.get_cmdline_user_args()[0].path_join(title+".png")
	root.get_texture().get_image().save_png(path)
	print("captured ",title)

func run():
	var editor=load("res://editor/main.tscn").instantiate()
	root.add_child(editor)
	for i in 65: await process_frame
	print("tiles ",editor.palette.get_child_count()," thumbnails ",editor.thumbnails.size()," size ",editor.palette.size)
	await capture("editor")
	editor.stage.set_view("2D")
	editor.navigate("Mundos")
	await capture("mapa")
	editor.stage.set_view("3D")
	editor.play_android=true
	editor.play()
	await capture("menu")
	editor.game.command("start")
	await capture("juego")
	editor.stop()
	quit()
