extends SceneTree
var errors=0
var job=""
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func _init(): run.call_deferred()
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	var d=preload("res://editor/platforms.gd").adventure()
	home.start(d,"Menús")
	var app=home.current
	var design=app.design
	for t in ["Fondo","Panel","Texto","Imagen","Botón","Indicador"]:
		design.add_element(t)
		if t=="Botón": design.update("raised",true)
		if t=="Imagen":
			design.import_image(ProjectSettings.globalize_path("res://assets/skies.png"))
			design.update("license","CC0-1.0")
		if t=="Panel":
			design.update("gradient",true)
			design.update("shadow",true)
	var path=ProjectSettings.globalize_path("user://qa/"+d.id+".nls")
	check(app.db.save(path) and app.db.open(path),"Diseño e imagen en NLS")
	var doc=app.db.data
	var widget=preload("res://runtime/widgets.gd").new()
	root.add_child(widget)
	widget.build(doc,app.db.root,"menu",func(value):job=value)
	await process_frame
	var button=widget.elements[4].get_child(-1)
	button.pressed.emit()
	check(job=="start" and widget.textures.size()==1 and widget.elements.size()==5,"Imagen y acción de botón")
	widget.update_metrics({"Puntos":492})
	check(widget.indicators[5][0].text.ends_with("492"),"Indicador enlazado")
	var build=preload("res://exporters/build.gd").new()
	check(build.stage(doc,app.db.root,"Web") and FileAccess.file_exists(build.work+"/resources/"+doc.menu.pictures.values()[0].file+".bytes"),"Exportar PNG con licencia")
	doc.menu.items[0].command="invalid"
	check(preload("res://runtime/model.gd").check(doc)!="","Rechazar acciones no registradas")
	quit(1 if errors else 0)
