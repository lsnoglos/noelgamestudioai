extends SceneTree
const F=preload("res://editor/racing.gd")
const Wire=preload("res://runtime/race_wire.gd")
const Field=Wire.Field
var errors=0
func test(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1

func _init():
	var doc=F.create()
	var f=Field.new()
	f.setup(doc)
	var ids={1:["Noel",true],2:["Ana",true],3:["Luis",true],4:["Mila",true]}
	f.lobby(ids,0)
	var a=f.drivers[1].drive
	var b=f.drivers[2].drive
	test(a.buy(0) and a.wallet.money==60 and b.wallet.money==120 and a.wallet.parts[0]>b.wallet.parts[0],"Taller y saldo independientes")
	f.start(ids,0,1)
	test(not f.command(1,"boost",0) and a.lane!=b.lane,"Cuenta atrás y parrilla")
	f.elapsed=.1
	for row in f.drivers.values(): row.drive.cooldown=1000
	f.input_frame(2,2,0.7,1)
	f.input_frame(2,1,-1,2)
	f.step(.016)
	test(b.turn>0 and b.distance>0 and not f.command(2,"jump",0),"Descartar entrada vieja y salto sin carga")
	b.jumps=3
	test(f.command(2,"jump",0) and f.command(2,"boost",0) and not f.command(2,"boost",0) and b.jumps==2 and a.service.boost_count==3,"Poderes validados por anfitrión")
	var car=f.pool.add_actor("car",0,104,10,true)
	var person=f.pool.add_civil(7.7,77,false)
	for id in f.grid:
		var d=f.drivers[id].drive
		var data=Wire.encode(f,id)
		test(Wire.valid(data,4,d),"Paquete acotado "+str(id))
		Wire.scenery(data,d)
		test(d.actors[0].id==car.id and is_equal_approx(d.actors[0].z+d.distance,104.0) and d.civilians.back().id==person.id,"Mismos actores en coordenadas de ruta")
		data[2][0]=NAN
		test(not Wire.valid(data,4,d),"Rechazar coordenada no finita")
	a.lane=9
	a.distance=a.service.stops[0].at
	a.service.energy=40
	for step in 20:
		f.input_frame(1,step+1,0,2)
		f.step(.016)
	var parked=a.distance
	var before=b.distance
	test(a.service.active==0 and not f.command(1,"meal",0),"Entrada y validación del tiempo de visita")
	for step in 320:
		f.input_frame(2,step+3,0,1)
		f.step(.016)
	test(a.distance==parked and a.service.energy==40 and b.distance>before+15 and b.service.energy<100,"Resto de usuarios avanza durante la visita")
	test(not f.command(1,"meal",5) and f.command(1,"meal",0) and not f.command(1,"meal",0) and a.wallet.money==50 and a.service.energy==50,"Compra única autorizada")
	for i in 35: f.step(.016)
	test(a.service.active==-1 and a.distance==parked,"Salir sin adelantar")
	f.withdraw(3)
	f.withdraw(4)
	b.distance=b.course.length-.01
	b.speed=10
	f.step(.016)
	a.distance=a.course.length-.01
	a.speed=10
	f.step(.016)
	var ranks=Wire.standings(Wire.encode(f,1)[2],["Noel","Ana","Luis","Mila"])
	test(f.complete and ranks[0].slot==1 and ranks[1].slot==0 and ranks[3].status==Field.LEFT,"Llegada por tiempo y abandonos")
	quit(1 if errors else 0)
