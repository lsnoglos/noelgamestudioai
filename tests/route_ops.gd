extends SceneTree
const F=preload("res://editor/racing.gd")
const T=preload("res://ai/tools.gd")
const C=F.C
var errors=0
func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func _init():
	var d=F.create()
	var t=T.new()
	for area in d.levels:
		area.capsules=area.capsules.filter(func(c):return c.key not in F.Road.Journey.PACK)
	var install=t.compact(d,0,"En todos los circuitos utiliza restaurantes y turbo")
	var plan=install.decode.call({"instalar":["stops","boost"]})
	var result=t.plan(d,0,plan)
	check(result and result.levels.all(func(a):return C.find(a,"shop")>=0 and C.find(a,"sequence")>=0 and C.find(a,"energy")>=0 and C.find(a,"boost")>=0),"Dependencias por circuito")
	check(not t.plan_area(d,0,plan) and C.find(d.levels[0],"boost")==-1,"Respetar alcance de área y copia original")
	var query=t.compact(result,0,"Ajusta el precio del agua a 17 y la recarga del turbo a 20 s")
	var order=query.decode.call({"agua":17,"recarga":20})
	var local=t.plan_area(result,0,order)
	check(local and C.option(local.levels[0],"shop","water")==17 and C.option(local.levels[1],"shop","water")==10,"Configuración local")
	order.ops[1].value=-1
	check(not t.plan(result,0,order) and C.option(result.levels[0],"shop","water")==10,"Revertir grupo inválido")
	order.ops[1].value=1
	order.ops[1].field="script"
	check(not t.plan(result,0,order),"Campo desconocido")
	var a=local.levels[0]
	var uid=a.capsules[C.find(a,"shop")].uid
	check(C.change(local,a,"duplicate","shop",null,uid) and C.tune(a,"shop","water",11) and C.option(a,"shop","water")==11,"Duplicar y configurar precio")
	check(C.change(local,a,"remove","shop") and C.option(a,"shop","water")==17,"Restaurar precio previo")
	var car=F.Road.new()
	car.setup(local,"")
	C.install(local,local.levels[0],"walkers")
	car.start(local.levels[0],0)
	car.speed=32
	car.wallet.money=500
	var o=car.add_civil(7.68,81,true)
	car.walk(.016)
	check("cruce" in car.events and o.cross<0 and o.z/car.speed>2,"Aviso previo")
	o.x=0
	o.z=1
	car.walk(.016)
	car.impact(o)
	check(car.wallet.money==200 and car.lives==3 and not o in car.civilians and car.events.count("peatón")==1,"Multa única")
	car.impact(car.add_civil(0,1,false))
	check(car.wallet.money==0 and car.fine_paid==200,"Sin saldo negativo")
	quit(1 if errors else 0)
