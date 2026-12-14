extends Node2D
const V=preload("res://runtime/validate2.gd")
const Session=preload("res://runtime/session2.gd")
const Sprites=preload("res://runtime/sprites.gd")
var art=Sprites.new()
var d
var folder
var hud
var audio
var mode="menu"
var initial=0
var idx=0
var area
var camera=Camera2D.new()
var scene
var hero:CharacterBody2D
var state
var actors={}
var enemies=[]
var shots=[]
var main
var boss
var bar
var view=Rect2()
var clock=0.0
var jump_request=0.0
var grace=0.0
var jumps=0
var cooldown=0.0
var victory=-1.0
var facing=1
var touched=false
var jumped=false
var health:
	get: return state.health
var lives:
	get: return state.lives
var trace:
	get: return state.events

func setup(data,root,index=0,preview=false):
	d=data.duplicate(true)
	folder=root
	initial=index
	audio=preload("res://runtime/audio.gd").new()
	audio.project=d
	audio.folder=root
	add_child(audio)
	add_child(camera)
	camera.anchor_mode=Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	var ui=CanvasLayer.new()
	add_child(ui)
	hud=preload("res://runtime/hud.gd").new()
	hud.ui=d
	hud.media_root=folder
	hud.action.connect(command)
	ui.add_child(hud)
	hud.pad.touch=preview or OS.has_feature("mobile")
	bar=ProgressBar.new()
	bar.show_percentage=false
	bar.visible=false
	hud.add_child(bar)
	hud.choice=mini(1,d.difficulties.size()-1)
	reset(1,false)
	screen("menu")

func screen(next):
	mode=next
	hud.screen(mode,state.score)
	if mode!="play": bar.hide()
	if next in ["win","lose"]:
		audio.music("")
		audio.play("victoria" if next=="win" else "derrota")
	if next=="menu": audio.music("ambiente")
	if is_instance_valid(audio.bg): audio.bg.stream_paused=next=="paused"

func command(k):
	match k:
		"start","restart": reset()
		"again":
			if mode=="win": reset(state.round_no+1)
		"menu": screen("menu")
		"pause","resume":
			if mode in ["paused","play"]: screen("play" if mode=="paused" else "paused")
		"jump":
			if mode=="play": jump_request=main.o.components.get("buffer",.15)
		"inventory": state.inform("Llaves %d · Monedas %d · %s"%[state.keys,state.coins,", ".join(state.powers.keys())])

func _input(e):
	if not hud: return
	if mode=="play": hud.pad.feed(e)
	elif e is InputEventKey and e.pressed and not e.echo:
		if mode=="paused" and e.keycode==KEY_ESCAPE: command("resume")
		if mode=="menu" and e.keycode==KEY_ENTER: command("start")

func reset(number=1,playing=true):
	state=Session.new()
	state.start(d,audio,hud.choice,number)
	var first=0 if number>1 else initial
	if playing and first==0: first=state.flow.resolve(d,state.values(),first,true)
	if first<0 or first>=d.levels.size():
		screen("win" if first>=d.levels.size() else "menu")
		return
	load_area(first)
	if playing:
		screen("play")
		state.event("inicio")
		print("Noel play | ",area.name," | ",state.diff.name)

func body(o,node,dim):
	var hit=CollisionShape2D.new()
	hit.shape=RectangleShape2D.new()
	hit.shape.size=dim
	node.add_child(hit)
	node.position=Vector2(o.x,o.y)
	node.rotation_degrees=o.angle
	node.set_meta("id",o.id)
	scene.add_child(node)
	return node

func spawn(o):
	var c=o.components
	var s={"o":o,"p":Vector2(o.x,o.y),"gone":false,"hit":0.0,"state":"reposo","clip":"reposo","hp":maxf(1,c.get("hp",1)*state.diff.hp*state.multiplier),"timer":1.0,"dead":false,"phase":1,"active":false}
	actors[o.id]=s
	if o.role=="jugador":
		main=s
		hero=body(o,CharacterBody2D.new(),Vector2(o.w*.52,o.h*.75))
		hero.collision_layer=2
		hero.collision_mask=1
		state.checkpoint=s.p
	elif o.role in V.SOLID:
		var node=AnimatableBody2D.new() if o.role=="móvil" else StaticBody2D.new()
		if o.role=="móvil": node.sync_to_physics=false
		s.body=body(o,node,Vector2(o.w,o.h))
	elif o.role in V.ENEMIES:
		enemies.append(s)
		s.max_hp=s.hp
		if o.role=="jefe": boss=s

func load_area(index):
	if scene:
		remove_child(scene)
		scene.queue_free()
	scene=Node2D.new()
	add_child(scene)
	actors.clear()
	enemies.clear()
	shots.clear()
	boss=null
	clock=0
	victory=-1
	cooldown=0
	facing=1
	jumps=0
	grace=0
	jump_request=0
	idx=index
	area=d.levels[idx]
	art.prepare(d,area,folder)
	var extra=mini(state.round_no-1,mini(12,int(d.progression.cap)-1))
	for l in area.layers:
		if not l.visible: continue
		for o in art.groups[l.id].duplicate():
			if o.hidden or o.role=="adorno": continue
			spawn(o)
			if extra>0 and o.role in V.ENEMIES and o.role!="jefe":
				var clone=o.duplicate(true)
				clone.id+="-variant"
				clone.x=minf(area.width-35,clone.x+178)
				clone.role="volador"
				clone.y=maxf(48,clone.y-138)
				clone.tint="#ffafa8"
				art.groups[l.id].append(clone)
				spawn(clone)
				extra-=1
	audio.music(area.music)
	state.event("entrada")
	state.inform(" · ".join(state.flow.messages+[area.name]))
	state.flow.messages.clear()
	state.flow.distance=0
	follow()

func follow():
	var size=get_viewport_rect().size.max(Vector2.ONE)
	var zoom=size.y/float(d.graphics.height)
	camera.zoom=Vector2.ONE*zoom
	view.size=size/zoom
	view.position=(hero.position-view.size*Vector2(d.touch.get("camera_x",.39),d.touch.get("camera_y",.57))).clamp(Vector2.ZERO,(Vector2(area.width,area.height)-view.size).max(Vector2.ZERO)) if area.camera!="Fija" else Vector2.ZERO
	camera.position=view.position
	queue_redraw()

func _draw():
	if not area: return
	draw_rect(view.grow(4),Color(area.ground))
	art.paint(self,view,clock,actors)
	if state.powers.has("escudo"):
		draw_arc(hero.position,main.o.h*.55,0,TAU,48,Color("62e9ff"),4,true)
	for shot in shots:
		var col=Color("ff534d") if shot.hostile else Color("ffcb3e")
		draw_circle(shot.p,15,Color(col,.35))
		draw_circle(shot.p,10,col)
		draw_circle(shot.p,5,Color.WHITE)

func movement(dt):
	var c=main.o.components
	var pad=hud.pad
	var input=pad.axis()
	if not touched and pad.touch and absf(input.x)>.15:
		touched=true
		print("Noel input | touch move")
	var speed=c.get("run",470) if pad.held.get("sprint",false) else c.get("speed",320)
	if state.powers.has("velocidad"): speed*=state.powers.velocidad.boost
	hero.velocity.x=move_toward(hero.velocity.x,input.x*speed,c.get("accel",2300)*dt)
	if abs(input.x)>.01: facing=sign(input.x)
	var ground=hero.is_on_floor()
	if ground:
		grace=c.get("grace",.105)
		jumps=0
	else: grace-=dt
	hero.velocity.y=minf(1280,hero.velocity.y+c.get("gravity",1790)*dt)
	var maximum=maxi(c.get("jumps",1),2 if state.powers.has("doble") else 1)
	if jump_request>0 and (grace>0 or maxi(1,jumps)<maximum):
		jumps=(0 if grace>0 else maxi(jumps,1))+1
		jump_request=0
		grace=0
		hero.velocity.y=-c.get("jump",750)
		state.fx("salto")
		if not jumped:
			jumped=true
			print("Noel input | jump")
	if not pad.held.get("jump",false) and hero.velocity.y< -240: hero.velocity.y+=1800*dt
	if state.powers.has("vuelo") and pad.held.get("jump",false): hero.velocity.y=-260
	jump_request-=dt
	cooldown-=dt
	if pad.held.get("fire",false) and cooldown<=0:
		var magic=state.powers.has("pulso")
		shots.append({"p":hero.position,"v":Vector2(790*facing,0),"ttl":1.06 if magic else .17,"hostile":false,"damage":c.get("power",28)*(1.25 if magic else 1.0)})
		state.fx("pulso")
		cooldown=maxf(.08,c.get("interval",.23))
	hero.move_and_slide()
	for i in hero.get_slide_collision_count():
		var hit=hero.get_slide_collision(i)
		var s=actors.get(hit.get_collider().get_meta("id",""))
		if not s or s.gone: continue
		match s.o.role:
			"rebote":
				if hit.get_normal().y<-.5: hero.velocity.y=-s.o.components.get("jump",1050)
			"bloque":
				if hit.get_normal().y>.5:
					state.score+=s.o.components.get("reward",50)
					state.fx("premio")
					remove_solid(s)
			"puerta":
				if state.keys>0:
					state.keys-=1
					remove_solid(s)
					state.inform("Puerta abierta")
					state.fx("premio")
				else: state.inform("Busca una llave")
	hero.position.x=clampf(hero.position.x,12,area.width-12)
	hero.position.y=maxf(10,hero.position.y)
	if hero.position.y>area.height+80: hurt(0,true)
	main.p=hero.position
	main.left=facing<0
	main.clip="daño" if main.hit>0 else ("salto" if not hero.is_on_floor() else ("correr" if absf(hero.velocity.x)>5 else "reposo"))
	main.hit=maxf(0,main.hit-dt)
	main.fade=.56 if state.invincible>0 and int(clock*12)%2 else 1.0

func remove_solid(s):
	s.gone=true
	s.body.collision_layer=0
	s.body.queue_free()

func hurt(damage,fall=false):
	if state.invincible<=0: main.hit=.2
	if state.hurt(damage,fall):
		if state.lives<=0:
			screen("lose")
			return
		hero.position=state.checkpoint
		hero.velocity=Vector2.ZERO
		shots.clear()

func damage_foe(s,value):
	if s.dead or (s.o.role=="jefe" and not s.active): return
	s.hp-=value
	s.hit=.16
	state.fx("impacto")
	if s.hp<=0:
		s.dead=true
		s.state="derrota"
		s.fade=1.0
		state.event("eliminar")
		state.score+=int(s.o.components.get("reward",0))
		if s.o.role=="jefe": victory=.9

func enemy(s,dt):
	if s.dead:
		s.fade=maxf(0,s.fade-dt*1.35)
		s.p.y+=95*dt
		s.gone=s.fade<=0
		return
	var o=s.o
	var c=o.components
	var delta=hero.position-s.p
	var active=delta.length()<=c.get("range",500)
	if o.role=="jefe":
		if not active and not s.active: return
		if not s.active:
			s.active=true
			audio.music("jefe")
		active=true
		s.phase=2 if s.hp<=s.max_hp*c.get("phase",.5) else 1
	var speed=c.get("speed",60)*state.diff.speed*state.multiplier*(1.55 if s.phase==2 else 1.0)
	var radius=maxf(c.get("patrol",110),1)
	s.hit=maxf(0,s.hit-dt)
	s.state="patrulla"
	if o.role in ["perseguidor","jefe"] and active:
		s.p.x=move_toward(s.p.x,hero.position.x,speed*dt)
		s.state="persecución"
	elif o.role!="tirador":
		s.p.x=o.x+sin(clock*speed/radius)*radius
	if o.role=="saltador": s.p.y=o.y-absf(sin(clock*2.7))*110
	if o.role in ["volador","perseguidor"]: s.p.y=o.y+sin(clock*2.3)*56
	s.left=delta.x>0
	if active and o.role in ["tirador","jefe"]:
		s.timer-=dt
		if s.timer<=0:
			s.timer=maxf(.32,c.get("interval",2)*state.diff.cooldown/(s.phase*state.multiplier))
			var aim=delta.normalized()
			for angle in ([-.28,0,.28] if s.phase==2 else [0]):
				shots.append({"p":s.p,"v":aim.rotated(angle)*300,"ttl":3,"hostile":true,"damage":c.get("damage",18)})
		s.clip="ataque" if s.timer<.36 else "reposo"
		s.state="ataque"
	delta=hero.position-s.p
	var margin=Vector2(o.w*.39+main.o.w*.24,o.h*.39+main.o.h*.34)
	if absf(delta.x)<margin.x and absf(delta.y)<margin.y:
		if delta.y< -margin.y*.52 and hero.velocity.y>35:
			damage_foe(s,100 if o.role=="jefe" else s.max_hp)
			hero.velocity.y=-560
		else: hurt(c.get("damage",18))

func interact():
	for s in actors.values():
		var o=s.o
		if s.gone or o.role in V.SOLID or o.role in V.ENEMIES or s==main: continue
		if not Rect2(s.p-Vector2(o.w,o.h)*.425,Vector2(o.w,o.h)*.85).intersects(Rect2(hero.position-Vector2(main.o.w*.23,main.o.h*.35),Vector2(main.o.w*.46,main.o.h*.7))): continue
		match o.role:
			"trampa": hurt(o.components.get("damage",24))
			"salida":
				if state.keys<o.components.get("keys",0): continue
				if state.flow.distance<area.get("travel",0):
					state.inform("Recorre %d px"%area.travel)
					continue
				if state.flow.cursor>=0 and d.sequence[state.flow.cursor].type=="Jefe" and boss and not boss.dead:
					state.inform("Vence al jefe antes de salir")
					continue
				state.event("salida")
				var next=int(o.components.get("target",0))
				next=idx+1 if next==0 else next-1
				advance_area(next)
				return
			_: s.gone=state.pickup(o)

func advance_area(fallback):
	var next=state.flow.resolve(d,state.values(),fallback)
	if next<0:
		state.inform(" · ".join(state.flow.messages))
		state.flow.messages.clear()
	elif next<d.levels.size(): load_area(next)
	else: screen("win")

func projectiles(dt):
	for shot in shots.duplicate():
		shot.ttl-=dt
		shot.p+=shot.v*dt
		if shot.hostile:
			if shot.p.distance_to(hero.position)<32:
				hurt(shot.damage)
				shot.ttl=0
		else:
			for s in enemies:
				if not s.dead and shot.p.distance_to(s.p)<s.o.w*.48+14:
					damage_foe(s,shot.damage)
					shot.ttl=0
					break
		if shot.ttl<=0: shots.erase(shot)

func _physics_process(dt):
	if not hud: return
	if mode!="play":
		follow()
		return
	clock+=dt
	if victory>=0:
		victory-=dt
		enemy(boss,dt)
		if victory<=0:
			victory=-1
			advance_area(d.levels.size())
		queue_redraw()
		return
	state.flow.distance=maxf(state.flow.distance,hero.position.x)
	state.tick(dt)
	if state.lives<=0: return screen("lose")
	if state.flow.next_area>=0:
		var to=state.flow.next_area
		state.flow.next_area=-1
		load_area(to)
		return
	for s in actors.values():
		if s.o.role=="móvil":
			var c=s.o.components
			var v=sin(clock*TAU/maxf(.2,c.get("period",4)))
			s.p=Vector2(s.o.x,s.o.y)+Vector2(c.get("distance",90),c.get("vertical",0))*v
			s.body.position=s.p
	movement(dt)
	if mode!="play": return
	for s in enemies:
		enemy(s,dt)
		if mode!="play": return
	projectiles(dt)
	if mode!="play": return
	interact()
	follow()
	hud.widgets.update_metrics({"Salud":state.health,"Vidas":state.lives,"Puntos":state.score,"Distancia":int(state.flow.distance),"Dinero":state.flow.money,"Nivel":idx+1})
	hud.status.text="Salud %d   ·   Vidas %d   ·   %d pts   ·   Ronda %d"%[state.health,state.lives,state.score,state.round_no]
	hud.hint.visible=state.hint_time>0 and mode=="play"
	hud.hint.text=state.notice
	bar.visible=boss!=null and boss.active and mode=="play"
	if bar.visible:
		bar.position=hud.size*Vector2(.35,.13)
		bar.size=Vector2(hud.size.x*.30,17)
		bar.value=boss.hp/boss.max_hp*100
