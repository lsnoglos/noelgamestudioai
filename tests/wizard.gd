extends SceneTree
const G=preload("res://ai/guide.gd")
var fails=0
func _init(): run.call_deferred()
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: fails+=1
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	var form=home.wizard("3D")
	await process_frame
	for i in 4:
		var plan={"template":G.TITLES[i],"actor":G.CAST[i][1]}
		if i<2: plan.merge({"hour":22,"effects":["rain","fog"],"profile":"Avanzado"})
		var d=G.build("3D" if i<2 else "2D",plan,form.settings)
		check(d and not G.M.check(d,true) and d.levels[0].objects.any(func(o):return o.asset==plan.actor and o.role=="jugador"),"Base jugable · "+plan.template)
	form.receive({"template":"Sin soporte"})
	check(not form.confirm_plan.visible,"Capacidad no disponible")
	form.settings.orientation="Horizontal"
	form.settings.platform="Android"
	form.receive({"template":"Noel Racing","actor":"coupe","hour":22,"effects":["rain","reflections"],"profile":"Equilibrado"})
	check(form.confirm_plan.visible,"Revisión")
	form.create(form.proposal)
	for i in 6: await process_frame
	var app=home.current
	check(app!=null and app.services.platform=="Android" and app.db.data.graphics.width==1280 and app.page=="Mundos" and "creatividad" in app.console,"Aplicar propuesta sin perder orientación")
	if app:
		app.play()
		check(app.game!=null,"Probar la base")
		app.stop()
	home.landing()
	var two=home.wizard("2D")
	two.surprise()
	for i in 6: await process_frame
	check(home.current and home.current.flat and not G.M.check(home.current.db.data,true),"Sorpréndeme 2D")
	home.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await process_frame
	quit(1 if fails else 0)
