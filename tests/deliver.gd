extends SceneTree
## Use the same editor opening, mutation and async export path as the portable GUI.
var app
var out
var target
func _init(): run.call_deferred()
func check(ok,label):
	if ok: print("OK · ",label)
	else:
		printerr("FAIL · ",label)
		quit(1)
		return false
	return true
func compile_game(name):
	app.navigate("Exportar")
	var s=app.services
	s.platform=target
	s.export_game(out)
	while s.worker: await process_frame
	if not s.output:
		printerr(s.info,"\n","\n".join(s.build.log).right(2500))
		return false
	print("Generated ",s.output)
	if target=="Android":
		return DirAccess.copy_absolute(s.output,out.path_join(name+".apk"))==OK
	return true
func run():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	target=args[1]
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	var source=out.path_join("NoelAdventure.nls")
	home.open(source)
	app=home.current
	if not check(app!=null and app.flat,"Inicio → NLS → editor 2D"): return
	await process_frame
	if not check(await compile_game("NoelAdventure-Android"),"Exportación desde el editor"): return
	if args.size()>2 and args[2]=="reexport":
		home.open(source)
		app=home.current
		var before=app.area().objects.size()
		app.stage.snap=false
		app.place("bat",Vector2(604,350))
		var d=app.db.data.duplicate(true)
		d.difficulties[1].lives=5
		d.sounds.premio="cura"
		for o in d.levels[0].objects:
			if o.asset=="coin":
				o.x=275
				break
		app.commit(d,"Editar mapa, vidas y sonido")
		var second=out.path_join("Edited.nls")
		app.write_project(second)
		home.open(second)
		app=home.current
		app.play()
		app.game.command("start")
		await physics_frame
		if not check(app.game.lives==5 and app.game.state.d.sounds.premio=="cura" and app.game.area.objects.size()==before+1 and app.game.area.objects.back().asset=="bat","Reapertura de edición y partida"): return
		app.stop()
		if not check(await compile_game("Edited"),"Reexportación desde el editor"): return
	home.queue_free()
	for frame in 8:
		OS.delay_msec(15)
		await process_frame
	quit()
