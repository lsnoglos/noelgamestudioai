extends SceneTree
const F=preload("res://editor/racing.gd")
const C=preload("res://runtime/capsules.gd")
const M=preload("res://runtime/model.gd")
var n=0
func test(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: n+=1
func _init(): suite.call_deferred()
func suite():
	var d=F.create()
	var a=d.levels[0]
	a.erase("capsules")
	for key in C.DEFINITIONS:
		var t=C.spec(key)
		test(t.has_all(["id","version","params","compatibility","description","operations","requirements","events","resources","dependencies"]),"Contrato "+key)
	var agent=preload("res://ai/tools.gd").new()
	var result=agent.plan(d,0,{"ops":[{"tool":"capsule.set","key":"rain","value":.65},{"tool":"capsule.set","key":"traffic","value":1.5}]})
	test(result and not a.has("capsules") and C.find(result.levels[0],"wet")>=0 and C.find(result.levels[0],"drive")>=0,"Dependencias y copia de trabajo")
	if not result:
		quit(1)
		return
	var current=result.levels[0]
	var count=current.capsules.size()
	C.install(result,current,"rain")
	test(current.capsules.size()==count,"Instalación idempotente")
	test(not agent.plan(result,0,{"ops":[{"tool":"capsule.remove","key":"wet"}]}),"Dependencia en uso")
	test(not agent.plan(result,0,{"ops":[{"tool":"capsule.set","key":"rain","value":9}]}),"Rango validado")
	test(not C.install(result,current,"combat"),"Rechazo por controlador")
	var state=F.Road.new()
	state.setup(result,"")
	state.start(current,0)
	test(is_equal_approx(state.course.traffic,current.course.traffic*1.5),"Tráfico efectivo sin alterar datos")
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(result,"Cápsulas")
	var app=home.current
	var panel=app.panel.capsules
	panel.apply("duplicate","rain")
	panel.apply("configure","rain",.35)
	test(is_equal_approx(C.read(app.area(),"rain"),.35),"Configurar copia")
	panel.destination=1
	panel.apply("reuse","rain",.35)
	test(is_equal_approx(C.read(app.db.data.levels[1],"rain"),.35),"Reutilizar en otra área")
	panel.apply("remove","rain")
	test(is_equal_approx(C.read(app.area(),"rain"),.65),"Eliminar y recuperar original")
	app.history(true)
	test(is_equal_approx(C.read(app.area(),"rain"),.35),"Deshacer")
	var path=ProjectSettings.globalize_path("user://qa/"+d.id+".nls")
	test(app.db.save(path) and app.db.open(path) and C.read(app.area(),"rain")==.35,"Persistencia NLS")
	var holder=Node3D.new()
	var mi=MeshInstance3D.new()
	holder.add_child(mi)
	mi.mesh=BoxMesh.new()
	var original=StandardMaterial3D.new()
	original.albedo_texture=GradientTexture1D.new()
	original.normal_enabled=true
	original.normal_texture=GradientTexture1D.new()
	original.metallic=.67
	original.roughness=.28
	mi.mesh.material=original
	preload("res://runtime/library.gd").tint(holder,Color.RED)
	var copy=mi.get_active_material(0)
	test(copy!=original and copy.albedo_texture==original.albedo_texture and copy.normal_texture==original.normal_texture and copy.metallic==original.metallic and copy.roughness==original.roughness and original.albedo_color==Color.WHITE and copy.albedo_color==Color.RED,"Tinte conserva PBR y textura original")
	holder.free()
	home.queue_free()
	for i in 6: await process_frame
	quit(1 if n else 0)
