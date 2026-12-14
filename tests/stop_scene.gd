extends SceneTree
## Identical runtime path in headless regression and optional real viewport captures.
const F=preload("res://editor/racing.gd")
var game
var errors=0
var folder=""
func _init(): run.call_deferred()
func check(value,label):
	print("PASS " if value else "FAIL ",label)
	if not value: errors+=1
func shot(id):
	if folder.is_empty(): return
	game.hud.queue_redraw()
	for frame in 4: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_jpg(folder.path_join(id+".jpg"),.91)
	print(id," · calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," · MiB ",Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0)
func run():
	if OS.get_cmdline_user_args(): folder=OS.get_cmdline_user_args()[0]
	root.content_scale_size=Vector2i(540,960)
	root.size=root.content_scale_size
	var doc=F.create()
	doc.rules.append(F.M.rule("compra","puntos",10))
	doc.rules.append(F.M.rule("turbo","puntos",2))
	check(F.M.check(doc,true)=="","Eventos utilizables por el editor")
	game=preload("res://runtime/race.gd").new()
	root.add_child(game)
	game.setup(doc,"")
	game.drive.path=""
	game.set_physics_process(false)
	game.command("start")
	var d=game.drive
	var j=d.service
	var r=game.road
	var pos=j.stops[0].at
	d.wallet.money=183
	d.distance=pos-228
	j.energy=100-100*d.distance/j.range_m
	d.speed=d.max_speed()
	d.charge=1
	d.jumps=3
	d.add_civil(-7.75,18,false)
	d.add_civil(7.75,26,false)
	d.add_actor("car",-3.94,35,12)
	var key=InputEventKey.new()
	key.keycode=KEY_SHIFT
	key.pressed=true
	game._input(key)
	game._physics_process(.016)
	for i in 23: game._physics_process(.016)
	check(j.boost_count==2 and r.flames.visible and r.traffic.size()==3 and r.boost_fx>0,"Tecla Turbo, escapes, cámara, tráfico y civiles")
	game.ttl=0
	await shot("turbo")
	game.command("jump")
	game._physics_process(.016)
	check(d.jumps==2 and j.boost_count==2 and r.particles.emission_shape==CPUParticles3D.EMISSION_SHAPE_BOX,"Salto y partículas")
	d.jump_y=0
	d.vertical=0
	j.boost_left=0
	j.energy=58
	d.distance=pos-39
	d.lane=5.25
	d.speed=29
	d.civilians.clear()
	d.actors.clear()
	d.add_actor("car",-3.9,120,12)
	r.frame(.016,"play")
	check(j.reserved(12,pos) and not j.reserved(-12,pos) and r.facades.has(0) and j.limit(pos)>10,"Reserva, acceso y fachada")
	game.held[5]="right"
	for frame in 195:
		if pos-d.distance<=d.brake_distance()+.35: game.held[6]="backward"
		game._physics_process(1.0/60)
		if frame==42: await shot("bahia")
		if game.mode=="visit": break
	check(game.mode=="visit" and d.speed==0 and j.active==0,"Frenada real dentro de la bahía")
	if game.mode!="visit": quit(1); return
	var still=[d.distance,d.lane,j.energy,d.elapsed,d.actors[0].z]
	game._physics_process(j.enabled.sequence*.252)
	check(r.driver.visible and r.door.visible,"Descenso animado")
	await shot("bajar")
	game._physics_process(j.enabled.sequence*.376)
	await shot("entrada")
	game._physics_process(j.enabled.sequence*.39)
	check(game.mode=="diner" and r.bar and [d.distance,d.lane,j.energy,d.elapsed,d.actors[0].z]==still,"Barra, pausa y menú")
	await shot("menu")
	game.command("meal/3")
	game.command("meal/3")
	game._physics_process(.34)
	check(game.points==12 and game.fade==1 and d.wallet.money==108 and j.energy==100,"Reglas de Turbo y compra, tope y fundido")
	game._physics_process(.13)
	check(game.mode=="play" and d.distance==still[0] and d.lane==still[1] and j.active==-1,"Retorno al mismo punto")
	d.distance=j.stops[1].at
	d.lane=9.45
	d.speed=0
	game.held[6]="backward"
	for i in 17: game._physics_process(.016)
	game._physics_process(j.enabled.sequence+.2)
	game.command("leave")
	game._physics_process(.5)
	check(game.mode=="play" and j.departed==1 and d.wallet.money==108,"Salida voluntaria")
	game.queue_free()
	for frame in 5: await process_frame
	quit(1 if errors else 0)
