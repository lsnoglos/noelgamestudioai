extends SceneTree
const F=preload("res://editor/racing.gd")
const M=preload("res://runtime/model.gd")
const Drive=preload("res://runtime/drive.gd")
var errors=0
func test(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func _init():
	var d=F.create()
	test(M.check(d,true)=="" and d.levels.size()==4,"Cuatro circuitos válidos · "+M.check(d,true))
	var library=preload("res://runtime/library.gd").new()
	for key in d.assets:
		var node=library.fetch(d.assets[key],"")
		test(node!=null and library.metadata.faces>0,"GLB "+key)
		if node: node.free()
	var drive=Drive.new()
	var path="user://test-"+M.uid()+".json"
	drive.setup(d,path)
	drive.start(d.levels[0],0,42)
	for i in 120: drive.advance(1.0/60,1,true,false)
	test(drive.speed>14 and drive.lane>5 and drive.actors.size()>0,"Acelerar, dirección y tráfico contrario")
	drive.actors.clear()
	for i in 90: drive.advance(1.0/60,0,true,true)
	test(drive.speed==0,"Frenar")
	drive.start(d.levels[1],1)
	drive.add_actor("car",0,2,11)
	drive.add_actor("car",0,2,11)
	drive.advance(.02,0,true,false)
	test(drive.lives==2 and drive.actors.is_empty() and drive.immune>0,"Choque, retirada e invulnerabilidad")
	drive.immune=0
	drive.speed=23
	drive.add_actor("car",2.4,2,14,true)
	for i in 20: drive.advance(.016,0,true,false)
	test(drive.lives==3 and drive.wallet.money==35,"Adelantamiento y corazón")
	drive.wallet.money=260
	drive.add_actor("dog",0,0,0)
	drive.advance(.016,0,true,false)
	test(drive.wallet.money==110 and drive.lives==3,"Veterinario sin premio")
	var limit=drive.max_speed()
	test(drive.buy(0) and drive.max_speed()>limit and not drive.buy(0),"Precio y velocidad real")
	var loaded=Drive.new()
	loaded.setup(d,path)
	test(loaded.wallet.parts[0]==1 and loaded.wallet.money==50 and loaded.wallet.track==1,"Persistencia de partida")
	drive.distance=125.5
	drive.lives=2
	drive.jumps=1
	drive.charge=1
	drive.suspend()
	loaded=Drive.new()
	loaded.setup(d,path)
	loaded.resume(d.levels[1],1)
	test(loaded.distance==125.5 and loaded.lives==2 and loaded.jumps==1 and loaded.wallet.money==50,"Continuar desde el punto guardado")
	drive.start(d.levels[2],2)
	for i in 1000: drive.advance(.017,0,false,false)
	test(drive.jumps==3 and drive.charge==1,"Recarga inicial")
	for j in 3:
		test(drive.jump() and not drive.jump(),"Impulso único "+str(j+1))
		for i in 27: drive.advance(.017,0,false,false)
		drive.add_actor("car",0,1,16)
		for i in 40: drive.advance(.017,0,false,false)
	test(not drive.jump() and drive.jump_y==0 and drive.charge<1 and drive.lives==3,"Aterrizaje y bloqueo de cuarto salto")
	for i in 1000: drive.advance(.017,0,false,false)
	test(drive.jumps==3,"Tres nuevos saltos")
	for i in 3:
		drive.immune=0
		drive.add_actor("car",0,1,16)
		drive.advance(.017,0,false,false)
	test(drive.finished and drive.lives==0 and "derrota" in drive.events,"Game Over")
	drive.start(d.levels[3],3)
	drive.distance=drive.course.length-.1
	drive.speed=30
	drive.advance(.016,0,true,false)
	test(drive.finished and drive.wallet.round==2 and drive.level()>2,"Ronda y progresión")
	DirAccess.remove_absolute(path)
	quit(1 if errors else 0)
