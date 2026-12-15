extends Node
const World=preload("res://runtime/world.gd")
const Library=preload("res://runtime/library.gd")
const Sound=preload("res://runtime/audio.gd")
const HUD=preload("res://runtime/hud.gd")
var flow=preload("res://runtime/progression.gd").new()
var data:Dictionary
var root=""
var mode="boot"
var world
var hud
var audio
var camera:Camera3D
var hero:CharacterBody3D
var player:Dictionary
var spawn:Vector3
var enemies=[]
var items=[]
var collected=[]
var trace=[]
var difficulty:Dictionary
var index=0
var start_area=0
var score=0
var lives=0
var health=0.0
var elapsed=0.0
var wait_time=0.0
var immune=0.0
var yaw=0.0
var pitch=.31
var footstep=0.0
var jumping=false
var display_time=0.0
var touch_preview=false
var bank=Library.new()
var combat=preload("res://runtime/combat_state.gd").new()
var combat_fx=preload("res://runtime/combat_fx.gd").new()
var combat_hud=preload("res://runtime/combat_hud.gd").new()
var captured=false
var net=null

func setup(project:Dictionary,folder:String,level=0,touch=false):
	data=project.duplicate(true)
	root=folder
	start_area=level
	touch_preview=touch
	audio=Sound.new()
	audio.project=data
	audio.folder=folder
	add_child(audio)
	hud=HUD.new()
	hud.ui=data
	hud.media_root=root
	add_child(hud)
	hud.pad.touch=touch or OS.has_feature("mobile")
	hud.action.connect(command)
	camera=Camera3D.new()
	camera.fov=62
	camera.far=300
	add_child(camera)
	camera.current=true
	add_child(combat_fx)
	hud.add_child(combat_hud)
	combat_hud.state=combat
	combat_hud.hide()
	load_area(level)
	if not OS.has_feature("web") and preload("res://runtime/lan_config.gd").enabled(data):
		net=preload("res://runtime/combat_lan.gd").new()
		add_child(net)
		net.setup(self)
	set_mode("menu")
	audio.play("ambiente")

func set_mode(value):
	mode=value
	hud.screen(mode,score)
	combat_hud.visible=mode=="play" and combat.first_person
	if is_instance_valid(combat_fx.weapon): combat_fx.weapon.visible=mode=="play" and combat.first_person and combat.armed
	capture_pointer(mode=="play" and combat.first_person and not hud.pad.touch)
	if world: world.process_mode=PROCESS_MODE_INHERIT if mode in ["play","menu"] else PROCESS_MODE_DISABLED
	if mode in ["win","lose"]: audio.play("victoria" if mode=="win" else "derrota")

func command(job):
	if net and (job=="lan/open" or net.active):
		net.command(job)
		return
	match job:
		"start","restart":
			difficulty=data.difficulties[clampi(hud.choice,0,data.difficulties.size()-1)]
			score=0
			lives=int(difficulty.lives)
			health=difficulty.health
			trace.clear()
			flow=preload("res://runtime/progression.gd").new()
			var first=flow.resolve(data,values(),0,true) if not start_area else start_area
			if first<0 or first>=data.levels.size(): return set_mode("win" if first>=data.levels.size() else "menu")
			load_area(first)
			set_mode("play")
			emit_rule("inicio")
			print("Noel play | ",world.area.name," | ",difficulty.name)
			if display_time<=0: message(world.area.name+"   ·   "+data.goal)
		"pause":
			if mode=="paused": set_mode("play")
			elif mode=="play": set_mode("paused")
		"resume": set_mode("play")
		"menu":
			load_area(start_area)
			set_mode("menu")
		"inventory":
			if combat.armed: reload_energy()
			else: message("Inventario   ·   "+(", ".join(collected) if collected else "vacío"))
		"switch_weapon": combat.select((combat.slot+1)%3)
		"jump": jumping=true

func load_area(number):
	if world:
		remove_child(world)
		world.queue_free()
	index=number
	world=World.new()
	world.bank=bank
	add_child(world)
	world.build(data,index,root,true)
	combat.bind(data.levels[index])
	if combat.armed and not is_instance_valid(combat_fx.weapon): combat_fx.build(camera)
	hud.pad.combat_mode=combat.armed
	camera.fov=preload("res://runtime/capsules.gd").read(data.levels[index],"fps",preload("res://runtime/capsules.gd").read(data.levels[index],"camera",62))
	if is_instance_valid(combat_fx.weapon): combat_fx.weapon.visible=mode=="play" and combat.first_person and combat.armed
	combat_hud.visible=mode=="play" and combat.first_person
	enemies.clear()
	items.clear()
	collected.clear()
	yaw=0
	pitch=0.0 if combat.first_person else .31
	wait_time=0
	immune=0
	jumping=false
	for obj in world.area.objects:
		if not world.nodes.has(obj.id): continue
		var body=world.nodes[obj.id]
		match obj.role:
			"jugador":
				player=obj
				hero=body
				spawn=body.position
				yaw=deg_to_rad(obj.angle)
				var art=body.get_node_or_null("Art")
				if art: art.visible=not combat.first_person
			"enemigo":
				enemies.append({"body":body,"obj":obj,"hp":obj.components.hp*difficulty.get("hp",1.0),"state":"reposo","start":body.position,"next":0.0,"hit":0.0})
			"colección","salud","salida": items.append({"body":body,"obj":obj})
	flow.distance=0
	if flow.messages: message(" · ".join(flow.messages))
	flow.messages.clear()
	if hero: follow()
	if mode=="play": capture_pointer(combat.first_person and not hud.pad.touch)
	emit_rule("entrada")

func capture_pointer(active):
	if DisplayServer.get_name()=="headless": return
	if active and not captured:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		captured=true
	elif not active and captured:
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		captured=false

func _exit_tree():
	capture_pointer(false)

func _input(e):
	if not hud: return
	if net and net.active:
		if net.overlay:
			if net.field and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE: net.command("pause")
			return
		if mode=="play" and e is InputEventKey and e.pressed and not e.echo:
			match e.keycode:
				KEY_R: net.command("reload"); return
				KEY_1: net.command("weapon/0"); return
				KEY_2: net.command("weapon/1"); return
				KEY_3: net.command("weapon/2"); return
		if mode=="play" and captured and e is InputEventMouseMotion:
			hud.pad.look+=e.relative
			return
		if mode=="play": hud.pad.feed(e)
		return
	if mode=="play" and combat.armed and e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_R: reload_energy(); return
			KEY_1: combat.select(0); return
			KEY_2: combat.select(1); return
			KEY_3: combat.select(2); return
	if mode=="play" and combat.first_person and captured and e is InputEventMouseMotion:
		hud.pad.look+=e.relative
		return
	if mode=="play" or (mode=="paused" and e is InputEventKey): hud.pad.feed(e)

func message(s):
	hud.hint.text=s
	hud.hint.visible=true
	display_time=2.4

func values():
	return {"salud":health,"vidas":lives,"puntos":score,"inventario":collected.size(),"poderes":int(immune>0)}

func emit_rule(kind,dt=0.0):
	if kind!="temporizador": trace.append(kind)
	if trace.size()>32: trace.pop_front()
	for r in flow.evaluate(data,kind,values(),dt):
		match r.action:
			"inventario": add_inventory(int(r.value))
			"poder": immune=maxf(.1,r.value)
			"puntos": score+=roundi(r.value*difficulty.get("points",1.0))
			"curar": health=minf(difficulty.get("health",100),health+r.value)
			"vidas": lives+=int(r.value)
			"mensaje": message(r.message)
			"sonido": audio.play(r.sound)

func add_inventory(count):
	if count<0: collected.resize(maxi(0,collected.size()+count))
	else:
		for i in mini(count,10000-collected.size()): collected.append("Objeto")

func damage(amount):
	if immune>0 or mode!="play": return
	var shield_before=combat.shield
	health=maxf(0,health-combat.absorb(amount))
	immune=.55
	audio.play("shield_hit" if combat.shield<shield_before else "daño")
	emit_rule("colisión")
	emit_rule("daño")
	if health<=0:
		lives-=1
		if lives<=0:
			set_mode("lose")
		else:
			hero.position=spawn
			hero.velocity=Vector3.ZERO
			health=difficulty.health
			combat.reset()
			immune=2
			message("Reaparición   ·   "+str(lives)+" vidas")

func ray(a,b,except):
	var q=PhysicsRayQueryParameters3D.create(a,b)
	q.exclude=[except.get_rid()]
	return world.get_world_3d().direct_space_state.intersect_ray(q)

func fire():
	if combat.first_person:
		fire_energy()
		return
	if wait_time>0 or mode!="play": return
	wait_time=player.components.interval
	var from=hero.position+Vector3.UP*1.15
	var facing=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var to=from+facing*28
	var best=28.0
	var target=null
	for foe in enemies:
		if foe.hp<=0: continue
		var end=foe.body.position+Vector3.UP*1.05
		var dist=from.distance_to(end)
		if dist>best or facing.dot(from.direction_to(end))<(.54 if dist<3 else .925): continue
		var hit=ray(from,end,hero)
		if hit.get("collider")!=foe.body: continue
		best=dist
		to=end
		target=foe
	if target: hit_enemy(target,player.components.power)
	else:
		to=ray(from,to,hero).get("position",to)
	var fx=MeshInstance3D.new()
	var mesh=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("7cffff")
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	mesh.surface_add_vertex(from)
	mesh.surface_add_vertex(to)
	mesh.surface_end()
	fx.mesh=mesh
	world.add_child(fx)
	fx.get_tree().create_timer(.11).timeout.connect(fx.queue_free)
	hero.rotation.y=yaw
	Library.animate(hero,player,"cast",false)
	audio.play("pulso")

func hit_enemy(target,amount):
	target.hp-=amount
	target.hit=.2
	audio.play("impacto",target.body.global_position)
	if target.hp<=0:
		target.state="muerte"
		target.body.collision_layer=0
		target.body.collision_mask=0
		Library.animate(target.body,target.obj,"death",false)
		emit_rule("eliminar")
	else: Library.animate(target.body,target.obj,"hit",false)

func reload_energy():
	if combat.reload(): audio.play("energy_reload")

func fire_energy():
	if mode!="play": return
	var before=combat.reload_left
	if not combat.armed and wait_time>0: return
	var amount=combat.shoot() if combat.armed else player.components.power
	if amount<=0:
		if before<=0 and combat.reload_left>0: audio.play("energy_reload")
		return
	wait_time=combat.cooldown if combat.armed else player.components.interval
	var from=camera.global_position
	var to=from-camera.global_transform.basis.z*75
	var hit=ray(from,to,hero)
	if hit:
		to=hit.position
		for foe in enemies:
			if foe.hp>0 and foe.body==hit.collider:
				hit_enemy(foe,amount)
				break
	if combat.effects>0 or not combat.armed:
		var muzzle=combat_fx.glow.global_position if combat.armed and is_instance_valid(combat_fx.glow) else from-camera.global_transform.basis.y*.14
		combat_fx.pulse(world,muzzle,to,combat.color(),maxf(.5,combat.effects),not hit.is_empty())
	audio.play(["energy_pulse","energy_plasma","energy_nova"][combat.slot] if combat.armed else "pulso")
	hero.rotation.y=yaw

func walk(body,v,dt):
	body.velocity.x=v.x
	body.velocity.z=v.z
	body.velocity.y-=19*dt
	body.move_and_slide()
	if v.length_squared()>.01: body.rotation.y=atan2(-v.x,-v.z)
	var a=world.area
	body.position.x=clampf(body.position.x,1-a.width*.5,a.width*.5-1)
	body.position.z=clampf(body.position.z,1-a.depth*.5,a.depth*.5-1)

func chase(foe,dt):
	if foe.hp<=0: return
	var body=foe.body
	var cfg=foe.obj.components
	var distance=body.position.distance_to(hero.position)
	foe.next-=dt
	foe.hit-=dt
	var velocity=Vector3.ZERO
	var can_see=false
	if distance<=cfg.range:
		var hit=ray(body.position+Vector3.UP,hero.position+Vector3.UP,body)
		can_see=hit.get("collider")==hero
	if foe.hit>0:
		foe.state="herido"
	elif can_see and distance<cfg.reach:
		foe.state="ataque"
		if foe.next<=0:
			foe.next=cfg.interval*difficulty.cooldown
			Library.animate(body,foe.obj,"attack",false)
			damage(cfg.damage*difficulty.damage*preload("res://runtime/capsules.gd").read(world.area,"combat",1))
	else:
		var dest=hero.position if can_see else foe.start+Vector3.RIGHT*sin(elapsed*.65)*cfg.patrol
		foe.state="persecución" if can_see else "patrulla"
		if body.position.distance_to(dest)>.26:
			velocity=body.position.direction_to(dest)*cfg.speed*difficulty.speed*(1 if can_see else .5)
		Library.animate(body,foe.obj,"run" if can_see else ("walk" if velocity.length()>.1 else "idle"))
	walk(body,velocity,dt)

func interact():
	for i in items.duplicate():
		var obj=i.obj
		if obj.role=="colección": i.body.rotation.y=elapsed*2
		if hero.position.distance_to(i.body.position)>1.65: continue
		match obj.role:
			"colección":
				collected.append(obj.label)
				emit_rule("recoger")
				message("Recogiste "+obj.label)
			"salud":
				if health>=difficulty.health: continue
				emit_rule("salud")
			"salida":
				if flow.distance<world.area.get("travel",0):
					message("Recorre %d m"%world.area.travel)
					continue
				if flow.cursor>=0 and data.sequence[flow.cursor].type=="Jefe" and enemies.any(func(enemy):return enemy.hp>0):
					message("Derrota a los guardianes antes de salir")
					continue
				if collected.size()<obj.components.required:
					message("Faltan %d sellos"%int(obj.components.required-collected.size()))
					continue
				emit_rule("salida")
				var next=flow.resolve(data,values(),index+1)
				if next<0:
					message(" · ".join(flow.messages))
					flow.messages.clear()
				elif next<data.levels.size(): load_area(next)
				else: set_mode("win")
				return
		audio.play("premio")
		items.erase(i)
		i.body.queue_free()

func follow():
	if combat.first_person:
		camera.position=hero.position+Vector3.UP*1.55
		camera.rotation=Vector3(-pitch,yaw,0)
		camera.h_offset=0
		camera.v_offset=0
		return
	var center=hero.position+Vector3.UP*1.45
	var dest=center+Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*5.4
	var hit=ray(center,dest,hero)
	if hit: dest=hit.position.lerp(center,.13)
	if center.distance_to(dest)<.15: return
	camera.position=dest
	camera.look_at(center)
	camera.h_offset=(.5-data.touch.get("camera_x",.5))*4
	camera.v_offset=(data.touch.get("camera_y",.5)-.5)*4

func _physics_process(dt):
	if net and net.active:
		net.tick(dt)
		return
	if mode!="play" or not hero: return
	emit_rule("temporizador",dt)
	if lives<=0: return set_mode("lose")
	if flow.next_area>=0:
		var to=flow.next_area
		flow.next_area=-1
		load_area(to)
		return
	flow.distance+=hero.velocity.length()*dt
	elapsed+=dt
	wait_time-=dt
	combat.tick(dt)
	immune-=dt
	display_time-=dt
	if display_time<=0: hud.hint.visible=false
	var pad=hud.pad
	var move=pad.axis()
	yaw-=pad.look.x*data.touch.sensitivity
	pitch=clampf(pitch+pad.look.y*data.touch.sensitivity,-1.42 if combat.first_person else -.1,1.42 if combat.first_person else 1.22)
	pad.look=Vector2.ZERO
	var cfg=player.components
	if jumping and hero.is_on_floor():
		hero.velocity.y=cfg.jump
		audio.play("salto")
	jumping=false
	var sprint=pad.held.get("sprint",false)
	var step=Vector3(move.x,0,move.y).rotated(Vector3.UP,yaw)*(cfg.run if sprint else cfg.speed)*preload("res://runtime/capsules.gd").read(world.area,"motion",1)
	walk(hero,step,dt)
	if combat.first_person:
		hero.rotation.y=yaw
		follow()
		combat_fx.update_view(combat,move.length()>.05,dt)
		combat_hud.health=health
		combat_hud.queue_redraw()
	if hero.position.y<-.48: damage(15)
	if pad.held.get("fire",false): fire()
	if wait_time<.12:
		var state="run" if sprint else "walk"
		Library.animate(hero,player,"jump" if not hero.is_on_floor() else (state if move.length()>.05 else "idle"))
	footstep-=dt
	if move.length()>.05 and hero.is_on_floor() and footstep<=0:
		footstep=.28 if sprint else .44
		audio.play("paso")
	for foe in enemies:
		chase(foe,dt)
		if mode!="play": return
	interact()
	follow()
	hud.widgets.update_metrics({"Salud":int(health),"Vidas":lives,"Puntos":score,"Distancia":int(flow.distance),"Dinero":flow.money,"Nivel":index+1})
	hud.status.text="  Salud %d     Vidas %d     Sellos %d     Puntos %d    "%[health,lives,collected.size(),score]
