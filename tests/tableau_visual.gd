extends SceneTree
func _init(): run.call_deferred()
func snap(file):
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	var out=OS.get_cmdline_user_args()[0].path_join(file+".png")
	if not im or im.save_png(out)!=OK:
		printerr("FAIL ",out)
		quit(1)
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open_tableau()
	var panel=home.current.tableau
	await process_frame
	panel.find_type(0)
	await snap("Taller")
	panel.play()
	await snap("Inicio")
	var play=panel.preview
	for level in [0,2,3,4,5,6]:
		play.session.load_stage(level)
		play.session.press(KEY_ENTER)
		play.session.hero.x=1150
		play.focus=1300
		play.session.tick(.015,1,true)
		await snap("Escena"+str(level))
	quit()
