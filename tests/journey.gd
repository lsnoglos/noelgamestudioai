extends SceneTree
const F=preload("res://editor/racing.gd")
const D=F.Road
const C=F.C
var failures=0
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures+=1
func _init():
	var doc=F.create()
	var area=doc.levels[0]
	for key in D.Journey.PACK: C.install(doc,area,key)
	check(F.M.check(doc,true)=="","Conjunto compatible")
	var path="user://test-"+F.M.uid()+".json"
	var old=FileAccess.open(path,FileAccess.WRITE)
	old.store_string(JSON.stringify({"money":302,"round":5,"metres":5454,"track":0,"runs":7,"parts":[2,5,1,0,6,3,0,0,0,0],"checkpoint":{"distance":10,"lane":1,"lives":2,"charge":1,"jumps":2,"elapsed":4}}))
	old.close()
	var d=D.new()
	d.setup(doc,path)
	d.resume(area,0)
	var j=d.service
	check(d.wallet.parts[1]==5 and j.recharge(5)<j.recharge(0) and d.lives==2 and d.wallet.money==302 and j.energy==100,"Migrar taller y punto de Alpha 6")
	check(is_equal_approx(d.max_speed()*3.6,142) and d.car.components.acceleration==8,"Velocidad base más Velocidad")
	d.cooldown=1000
	d.speed=d.max_speed()
	for n in 3:
		check(d.boost() and not d.boost(),"Un impulso por pulsación")
		for i in 181: d.advance(1.0/60,0,true,false)
		check(d.speed>d.max_speed(),"Pico temporal")
	check(not d.boost() and d.jumps==2 and j.boost_count==0,"Cuarto impulso bloqueado, nitrógeno intacto")
	var peak=d.speed
	d.advance(.1,0,true,false)
	check(d.speed<peak and d.speed>d.max_speed(),"Transición gradual")
	for i in 120: d.advance(1.0/60,0,true,false)
	check(is_equal_approx(d.speed,d.max_speed()) and j.boost_charge>0,"Crucero y recarga")
	d.suspend()
	var resume=D.new()
	resume.setup(doc,path)
	resume.resume(area,0)
	check(is_equal_approx(resume.service.energy,j.energy) and is_equal_approx(resume.service.boost_charge,j.boost_charge) and resume.jumps==2,"Recuperar batería, recarga y saltos")
	for i in 700: d.advance(1.0/60,0,false,false)
	check(j.boost_count==3 and d.boost(),"Tres nuevos impulsos")
	d.suspend()
	resume.setup(doc,path)
	resume.resume(area,0)
	check(resume.service.boost_count==2 and resume.service.boost_left>0,"Continuar impulso activo")
	d.start(area,0)
	d.cooldown=10000
	while not d.finished and d.elapsed<110: d.advance(1.0/60,0,true,false)
	check("agotamiento" in d.events and absf(d.distance/area.course.length-.9)<.001 and d.lives==3,"Agotamiento por distancia sin perder vidas")
	d.start(area,0)
	d.cooldown=10000
	d.distance=j.stops[0].at
	for n in 25: d.advance(.02,0,false,true)
	check(j.active<0,"Fuera de la bahía")
	d.lane=j.side+2.5
	d.speed=15
	d.advance(.02,0,true,false)
	check(j.active<0,"Pasar de largo")
	for n in 65: d.advance(.02,0,false,true)
	check(j.active==0,"Frenar y estacionar")
	var at=d.distance
	var energy=j.energy
	d.advance(10,1,true,false)
	check(d.distance==at and j.energy==energy and not d.jump() and not d.boost(),"Inmovilizar durante la visita")
	d.wallet.money=9
	check(not d.purchase(0) and not d.purchase(-1) and d.wallet.money==9,"Rechazar compra sin fondos")
	d.wallet.money=163
	j.energy=40
	check(d.purchase(4) and d.wallet.money==68 and j.energy==100 and not d.purchase(2),"Cobro y tope")
	d.leave_stop()
	for i in 30: d.advance(.02,0,false,true)
	check(d.distance==at and j.active==-1,"Regreso en el lugar exacto sin reactivar")
	check(C.tune(area,"shop","pizza",70) and not C.tune(area,"shop","pizza",-1),"Precio editable con validación")
	DirAccess.remove_absolute(path)
	quit(1 if failures else 0)
