extends SceneTree
const Factory=preload("res://editor/racing.gd")
const Widgets=preload("res://runtime/widgets.gd")
const Journey=preload("res://runtime/journey.gd")
var errors=0
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func _init(): run.call_deferred()
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(Factory.create(),"Mundos")
	var app=home.current
	app.switch_level(1)
	await process_frame
	var stage=app.stage
	var car=Factory.Road.player(app.area())
	var before=stage.focus
	var distance=stage.distance
	app.select(car.id)
	verify(stage.focus==before and stage.distance==distance,"Seleccionar sin zoom ni desplazamiento")
	app.center_on()
	verify(stage.distance>=8 and stage.distance<distance,"Encuadre proporcionado al modelo")
	stage.fit_world()
	var target=stage.focus
	stage.move_camera(Vector2.RIGHT,.5)
	verify(stage.focus!=target,"Mover cámara sin alterar el proyecto")
	app.navigate("Mundos")
	app.show_stage_view("Recorrido")
	var stops=Journey.layout(app.area())
	verify(stage.mode=="Recorrido" and not stage.view.visible and stops.size()==3 and is_equal_approx(stops[0].at,725.0),"Mapa de los 2900 m y restaurantes reales")
	var box=stage.route_box()
	stage.route_at=stage.route_distance(box.position+box.size*Vector2(.5,.5))
	verify(is_equal_approx(stage.route_at,1450.0),"Consultar distancia de circuito")
	app.preview_route()
	verify(app.game and app.game.index==1 and is_equal_approx(app.game.drive.distance,1450.0) and app.game.drive.path=="","Probar tramo sin guardar progreso")
	app.stop()
	await process_frame
	app.navigate("Menús")
	var design=app.design
	verify(design.native_menu and design.race_preview.visible,"Vista real de menú de Racing")
	design.race_selected="continue"
	design.update_native(0,"Reanudar carrera")
	design.update_native(1,44)
	var doc=app.db.data
	var changed=Widgets.race_buttons(doc)["continue"]
	verify(changed[0]=="Reanudar carrera" and changed[1]==44 and Factory.M.check(doc,true)=="","Editar botón real y validar")
	var bad=doc.duplicate(true)
	bad.menu.race_buttons["continue"][1]=399
	verify(Factory.M.check(bad,true)!="","Rechazar posición inválida")
	var path=ProjectSettings.globalize_path("user://qa/visual-"+doc.id+".nls")
	verify(app.db.save(path) and app.db.open(path),"Guardar y reabrir NLS")
	verify(Widgets.race_buttons(app.db.data)["continue"][0]=="Reanudar carrera","Persistencia del menú editado")
	var b=preload("res://exporters/build.gd").new()
	var ok=b.stage(app.db.data,app.db.root,"Windows")
	var staged=JSON.parse_string(FileAccess.get_file_as_string(b.work.path_join("game.noel"))) if ok else {}
	verify(ok and Widgets.race_buttons(staged)["continue"][1]==44,"La exportación conserva el menú real")
	app.play()
	await process_frame
	var game=app.game
	if game:
		game.drive.path=""
		# Exercise the same coordinates used by the native renderer.
		var row=Widgets.race_buttons(game.data)["continue"]
		verify(row[0]=="Reanudar carrera" and row[1]==44,"Runtime recibe botón editado")
		app.stop()
	else: verify(false,"Abrir juego editado")
	home.queue_free()
	for i in 10: await process_frame
	quit(1 if errors else 0)
