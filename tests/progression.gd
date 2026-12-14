extends SceneTree
const F=preload("res://editor/platforms.gd")
const S=preload("res://editor/story.gd")
const Flow=preload("res://runtime/progression.gd")
var errors=0
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func _init(): run.call_deferred()
func run():
	var d=F.adventure()
	d.sequence=[S.step("Introducción",0,"Despierta"),S.step("Área",0,"Bosque"),S.step("Misión",0,"Entrega"),S.step("Jefe",1,"Fortaleza"),S.step("Final",0,"Fin")]
	var f=Flow.new()
	verify(f.resolve(d,{},0,true)==0 and f.messages[0]=="Despierta","Introducción y primera área")
	verify(f.resolve(d,{"puntos":10},1)==-1,"Misión obligatoria")
	d.sequence[2].optional=true
	d.sequence[2].alt=d.sequence[4].id
	verify(f.resolve(d,{"puntos":10},1)==2,"Final alternativo")
	verify(f.resolve(d,{"puntos":150},1)==1 and f.completed.size()==1,"Misión y jefe")
	var r=F.M.rule("temporizador","sumar",2)
	r.interval=.5
	r.once=true
	r.key="llaves"
	r.conditions=[{"field":"salud","key":"","op":">","value":5},{"field":"vidas","key":"","op":"=","value":3}]
	r.then=[{"action":"dinero","value":45},{"action":"transición","value":2},F.M.rule("inicio","puntos",33)]
	d.rules=[r]
	verify(F.M.check(d,true)=="","Estructura con cadenas")
	f.evaluate(d,"temporizador",{"salud":1,"vidas":3},.5)
	verify(f.money==0,"Todas las condiciones necesarias")
	var values={"salud":9,"vidas":3}
	f.evaluate(d,"temporizador",values,.2)
	verify(f.money==0,"Esperar intervalo")
	var acts=f.evaluate(d,"temporizador",values,.31)
	f.evaluate(d,"temporizador",values,1)
	verify(f.variables.llaves==2 and f.next_area==1 and f.money==45 and acts[0].value==33,"Una vez, variable, dinero, transición y puntos")
	r.once=false
	f=Flow.new()
	for i in 2: f.evaluate(d,"temporizador",values,.5)
	verify(f.money==90 and f.variables.llaves==4,"Repetición")
	r.then[1].value=9
	verify(F.M.check(d)!="","Rechazar destinos incorrectos")
	r.then[1].value=2
	r.then.append({"action":"mensaje","value":0})
	verify(F.M.check(d)!="","Rechazar mensajes incompletos en acciones encadenadas")
	r.then.pop_back()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(d,"Historia")
	for k in ["Misiones","Eventos","Mundos","Controles"]: home.current.navigate(k)
	home.current.panel.story.alter("add","Transición")
	verify(home.current.db.data.sequence.size()==6,"Alta por el organizador")
	home.current.history(true)
	verify(home.current.db.data.sequence.size()==5,"Deshacer paso")
	quit(1 if errors else 0)
