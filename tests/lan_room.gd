extends SceneTree
const LAN=preload("res://runtime/lan.gd")
var errors=0
var rooms=[]
var denial=""
var frames=0
func _init(): run.call_deferred()
func test(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: errors+=1

func create(key="project"):
	var room=LAN.new()
	var bucket=Node.new()
	root.add_child(bucket)
	room.name="Network"
	bucket.add_child(room)
	room.setup({"players":4,"mode":"LAN","version":1,"discovery":true},key,4)
	rooms.append(room)
	return room

func until(fn,ms=3500):
	var end=Time.get_ticks_msec()+ms
	while not fn.call() and Time.get_ticks_msec()<end:
		OS.delay_msec(2)
		await process_frame
	return fn.call()

func run():
	var host=create()
	var client=create()
	client.browse()
	test(host.open_host("Noel"),"Crear servidor ENet")
	test(not client.announcement("127.0.0.1","NOEL|1|wrong|1|3|Name".to_utf8_buffer(),1) and not LAN.local_ip("8.8.8.8"),"Rechazar anuncios ajenos e IP externa")
	var found=await until(func():return not client.found.is_empty(),2200)
	print("Descubrimiento en adaptador · ",client.found)
	test(found,"Descubrir por UDP")
	test(client.connect_to("Luz","127.0.0.1") and await until(func():return client.phase=="lobby"),"Unión por IP y RPC")
	if client.phase=="lobby":
		var bad=create("different")
		bad.ended.connect(func(reason):denial=reason)
		bad.connect_to("Incompatible","127.0.0.1")
		test(await until(func():return "incompatible" in denial) and host.members.size()==2,"Rechazar versión de proyecto")
		client.send("choice",3)
		client.send("ready",true)
		await until(func():return host.members[client.me][1])
		test(host.selection==0 and not host.can_start(),"Solo el anfitrión elige y todos se preparan")
		host.send("choice",2)
		test(await until(func():return client.selection==2 and not client.members[client.me][1]),"Cambio de circuito borra Listo")
		await until(func():return host.deadlines.is_empty())
		var third=create()
		var fourth=create()
		third.connect_to("Sol","127.0.0.1")
		fourth.connect_to("Dani","127.0.0.1")
		test(await until(func():return third.members.size()==4 and fourth.members.size()==4 and host.members.size()==4),"Cuatro jugadores en la misma sala")
		third.send("ready",true)
		fourth.send("ready",true)
		host.send("ready",true)
		client.send("ready",true)
		if await until(host.can_start): host.send("begin")
		test(await until(func():return client.phase=="race" and third.phase=="race" and fourth.phase=="race"),"Inicio conjunto")
		host.controls.connect(func(_id,_seq,_steer,_flags):frames+=1)
		client.input_frame(1,INF,0)
		client.input_frame(2,0.7,1)
		test(await until(func():return frames==1),"Descartar control no finito")
		client.close()
		test(await until(func():return host.members.size()==3 and third.members.size()==3),"Desconexión del invitado")
		host.close()
		test(await until(func():return third.phase=="idle" and fourth.phase=="idle"),"Cierre del anfitrión")
	for room in rooms: room.get_parent().queue_free()
	for i in 5: await process_frame
	quit(1 if errors else 0)
