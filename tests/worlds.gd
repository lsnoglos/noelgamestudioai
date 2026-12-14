extends SceneTree
const F=preload("res://editor/platforms.gd")
const S=preload("res://editor/story.gd")
const Racing=preload("res://editor/racing.gd")
var errors=0

func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1

func _init(): run.call_deferred()

func run():
	var d=F.adventure()
	d.sequence=[S.step("Área",0,"Bosque"),S.step("Jefe",1,"Fortaleza"),S.step("Final",0,"Victoria")]
	d.rules.append(F.M.rule("inicio","transición",2))
	var exits=d.levels[0].objects.filter(func(o):return o.role=="salida")
	exits[0].components.target=2
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(d,"Mundos")
	var app=home.current
	var worlds=app.panel.story
	var lists=app.inspector.get_children().filter(func(c):return c is ItemList)
	verify(lists.size()==1 and lists[0].item_count==2,"Lista de mundos con todas las áreas")
	var name0=d.levels[0].name
	var name1=d.levels[1].name
	app.switch_level(1)
	worlds.move_area(-1)
	var live=app.db.data
	verify(app.idx==0 and live.levels[0].name==name1 and live.levels[1].name==name0,"Reordenar áreas")
	verify(live.sequence[0].area==1 and live.sequence[1].area==0 and live.rules.back().value==1,"Remapear historia y reglas")
	var moved=live.levels[1].objects.filter(func(o):return o.role=="salida")
	verify(moved[0].components.target==1,"Remapear salida explícita")
	worlds.remove_area()
	verify(app.db.data.levels.size()==2,"Proteger áreas referenciadas")
	worlds.duplicate_area()
	live=app.db.data
	verify(live.levels.size()==3 and app.idx==2 and F.M.check(live)=="","Duplicar área con IDs únicos")
	worlds.remove_area()
	verify(app.db.data.levels.size()==2,"Eliminar área sin referencias")
	worlds.draft={"width":4096,"height":720,"travel":4096,"environment":"Exterior","theme":"Vacía","name":"Mi área creativa"}
	verify(worlds.create_area() and app.idx==2 and app.area().name=="Mi área creativa" and app.area().objects.is_empty(),"Crear área vacía con nombre y medidas")
	var baseline=app.db.data.duplicate(true)
	var tools=app.tools
	tools.area_scope=2
	var grammar=tools.compact(baseline,2,"Construye un bosque con un escudo")
	var proposal=grammar.decode.call({"areas":[{"theme":"Bosque","items":["shield"]}]})
	tools.area_scope=-1
	verify(proposal.ops[0].area==3,"La gramática apunta al área vacía actual")
	var wrong={"ops":[{"tool":"sprite.place","area":1,"asset":"coin","x":100,"y":100}]}
	verify(not tools.plan_area(baseline,2,wrong),"Rechazar cambios a otras áreas")
	verify(not tools.plan_area(baseline,2,{"ops":[{"tool":"game.lives","value":9}]}),"Rechazar cambios globales")
	var s=app.services
	s.revision=app.db.revision
	s.level=app.idx
	s.area_only=true
	s.prompt="Bosque con escudo"
	s.review(proposal)
	verify(not s.proposal.is_empty(),"Revisar propuesta de área mediante servicio existente")
	s.accept()
	live=app.db.data
	verify(live.levels.size()==3 and live.levels[0]==baseline.levels[0] and live.levels[1]==baseline.levels[1],"Conservar todas las demás áreas")
	verify(live.levels[2].name=="Mi área creativa" and live.levels[2].objects.any(func(o):return o.role=="escudo") and F.M.check(live,true)=="","Aplicar área jugable conservando su nombre")
	app.history(true)
	verify(app.area().objects.is_empty(),"Deshacer propuesta completa")
	var race=Racing.create()
	var registry=preload("res://ai/tools.gd").new()
	var result=registry.plan_area(race,0,{"ops":[{"tool":"capsule.set","key":"rain","value":0.9}]})
	verify(result and result.levels[1]==race.levels[1] and result.racing==race.racing,"Cápsula 3D limitada al circuito")
	verify(not registry.plan_area(race,0,{"ops":[{"tool":"race.workshop","price":90}]}),"Rechazar cambio de economía general desde un área")
	quit(1 if errors else 0)
