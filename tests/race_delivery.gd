extends SceneTree
const M=preload("res://runtime/model.gd")
const Drive=preload("res://runtime/drive.gd")
var out
var target
var app
func _init(): run.call_deferred()

func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: quit(1)
	return ok

func compile_game(name):
	app.navigate("Exportar")
	var s=app.services
	s.platform=target
	s.export_game(out)
	while s.worker: await process_frame
	if not s.output:
		printerr(s.info,"\n","\n".join(s.build.log).right(3000))
		return false
	for line in s.build.log:
		if "SCRIPT ERROR" in line or "Parse Error" in line:
			printerr(line)
			return false
	print("Produced ",s.output)
	if target=="Android": return DirAccess.copy_absolute(s.output,out.path_join(name+".apk"))==OK
	return FileAccess.file_exists(s.output)

func run():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	target=args[1]
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	var file=out.path_join("NoelRacing.nls")
	home.open(file)
	app=home.current
	if not check(app and not app.flat and app.db.data.has("racing") and not app.stage.world.missing,"Proyecto de carreras en editor 3D"): return
	await process_frame
	if not check(await compile_game("NoelRacing-Android"),"Exportación original desde la aplicación"): return
	home.open(file)
	app=home.current
	var doc=app.db.data.duplicate(true)
	var a=doc.levels[0]
	var car=Drive.player(a)
	car.asset="coupe"
	car.label=doc.assets.coupe.label
	car.components.top=159
	a.objects[1].x=-19
	app.commit(doc,"Cambiar vehículo, velocidad y posición")
	var second=out.path_join("RacingEdited.nls")
	app.write_project(second)
	home.open(second)
	app=home.current
	app.play()
	if not check(app.game!=null,"Iniciar simulación"): return
	app.game.drive.path=""
	app.game.command("start")
	await physics_frame
	var state=app.game.drive
	if not check(state.car.asset=="coupe" and state.max_speed()>44 and app.game.road.area.objects[1].x==-19,"Prueba del vehículo y el escenario editados"): return
	app.game.command("pause")
	app.stop()
	if not check(await compile_game("RacingEdited"),"Reexportación de la variante"): return
	home.queue_free()
	for i in 10: await process_frame
	quit()
