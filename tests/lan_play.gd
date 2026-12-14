extends SceneTree
## Run through tests/lan_pair.py. Only the host stages a mid-race fixture.
const F=preload("res://editor/racing.gd")
const Race=preload("res://runtime/race.gd")
var g
var net
var r
var hosting
var folder=""
var failed=false
func _init(): run.call_deferred()
func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failed=true
		print("State ",r.phase," ",r.message," ",g.mode," ",net.clock," ",net.board)
		quit(1)
	return ok

func until(fn,limit=14000):
	var end=Time.get_ticks_msec()+limit
	while not fn.call() and Time.get_ticks_msec()<end: await process_frame
	return fn.call()

func capture(label):
	if not folder: return
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(folder.path_join(label+".jpg"),.9)

func run():
	var args=OS.get_cmdline_user_args()
	hosting=args[0]=="host"
	if args.size()>1: folder=args[1]
	root.content_scale_size=Vector2i(540,960)
	root.size=root.content_scale_size
	var doc=F.create()
	var path=""
	if hosting:
		var db=preload("res://editor/storage.gd").new()
		if not db.open("res://docs/pruebas/NoelRacing-LAN-Qwen3.nls"): quit(1); return
		doc=db.data
		path=db.root
	g=Race.new()
	root.add_child(g)
	g.setup(doc,path)
	g.drive.path=""
	var balance=g.drive.wallet.money
	var before=g.drive.wallet.duplicate(true)
	g.command("lan/open")
	net=g.net
	r=net.room
	net.screen.nick.text="Noel" if hosting else "Elena"
	print("Protocol key ",r.code)
	if hosting:
		g.command("lan/host")
		if not check(r.hosting,"Host en copia NLS de Qwen"): return
		g.command("lan/next")
		if not check(await until(func():return r.members.size()==2,22000),"Dos procesos unidos"): return
		g.command("lan/ready")
		if not check(await until(r.can_start),"Ambos listos"): return
		await capture("sala")
		g.command("lan/start")
	else:
		var detected=await until(func():return r.found.has("127.0.0.1"),4200)
		if detected: g.command("lan/ip/127.0.0.1")
		else:
			net.screen.ip.text="127.0.0.1"
			g.command("lan/connect")
		if not check(await until(func():return r.phase=="lobby" and r.selection==1 and g.drive.wallet.money==120),"Cliente recibe circuito y saldo"): return
		g.command("lan/shop")
		g.command("buy/0")
		if not check(await until(func():return g.drive.wallet.parts[0]==1 and g.drive.wallet.money==60),"Compra individual del cliente en taller"): return
		g.command("lan/back")
		g.command("lan/ready")
	if not check(await until(func():return g.mode=="play" and net.clock>.1 and g.road.opponents.size()==1,22000),"Arranque con vehículo remoto"): return
	if hosting:
		var host=net.field.drivers[1].drive
		var guest=net.field.drivers[net.ids[1]].drive
		host.jumps=3
		host.charge=1
		g.command("jump")
		if not check(await until(func():return g.drive.rivals[0].boost and guest.service.boost_count==2 and host.service.boost_count==3),"Turbo del invitado validado y visible"): return
		await capture("carrera")
		if not check(host.wallet.money==120 and guest.wallet.money==60,"Saldos separados"): return
		var stop=host.service.stops[0].at
		host.jump_y=0
		host.vertical=0
		host.speed=0
		host.distance=stop
		host.lane=9.45
		host.service.energy=40
		g.held[44]="backward"
		if not check(await until(func():return g.mode=="visit"),"Anfitrión en la bahía"): return
		var at=guest.distance
		if not check(await until(func():return g.mode=="diner") and guest.distance>at+8,"El invitado avanza durante la visita"): return
		g.command("meal/3")
		if not check(await until(func():return g.mode=="play") and host.wallet.money==45 and host.service.energy>=89 and absf(host.distance-stop)<1,"Compra, energía y retorno individual"): return
		guest.distance=guest.course.length-.05
		guest.speed=22
		if not check(await until(func():return guest.finished),"Meta del invitado"): return
		host.distance=host.course.length-.05
		host.speed=22
		if not check(await until(func():return net.complete and net.board[0].name=="Elena"),"Tabla final autoritativa"): return
		await capture("clasificacion")
		if not check(await until(func():return r.members.size()==1),"Salida del invitado"): return
		g.command("lan/again")
		if not check(r.phase=="lobby" and g.drive.wallet.money==host.wallet.money,"Otra carrera con el mismo taller"): return
	else:
		g.command("turbo")
		if not check(await until(func():return g.drive.rivals[0].jump>0 and g.drive.service.boost_count==2 and "turbo" in g.trace),"Salto rival, Turbo local y notificación RPC"): return
		if not check(await until(func():return net.board.any(func(row):return row.stop)),"Visita remota anunciada"): return
		var at=g.drive.distance
		if not check(await until(func():return g.drive.distance>at+40 and not g.drive.actors.is_empty() and not g.drive.civilians.is_empty()),"Tráfico y peatones sincronizados"): return
		if not check(await until(func():return net.complete and g.mode=="lanboard" and net.board[0].name=="Elena",23000),"Clasificación del cliente"): return
	g.command("lan/leave")
	if not check(g.mode=="menu" and g.drive.wallet==before and g.drive.wallet.money==balance,"Partida individual intacta"): return
	g.queue_free()
	for i in 8: await process_frame
	quit(1 if failed else 0)
