extends Node3D
signal leave_editor
const Drive=preload("res://runtime/drive.gd")
const Road=preload("res://runtime/road.gd")
const Audio=preload("res://runtime/audio.gd")
const Flow=preload("res://runtime/progression.gd")
var flow=Flow.new()
var points=0
var items=0
var upcoming=-1
var drive=Drive.new()
var net
var data
var root
var index=0
var road
var audio=Audio.new()
var motor
var hud
var overlay=preload("res://runtime/widgets.gd").new()
var backdrop=preload("res://runtime/widgets.gd").new()
var mode="menu"
var preview=false
var start_area=0
var notice=""
var ttl=0.0
var trace=[]
var hero=null
var last_brake=false
var save_clock=0.0
var held={}
var braking=false
var accelerating=false
var steer=0.0
var visit_clock=0.0
var fade=0.0
var origin_screen="menu"

func setup(project,folder,level=0,_touch=false):
	data=project.duplicate(true)
	root=folder
	start_area=level
	audio.project=data
	audio.folder=folder
	add_child(audio)
	var path="user://garage-"+data.racing.save_id+("-preview" if preview else "")+".json"
	drive.prefs.tilt=data.touch.get("tilt",false)
	drive.prefs.sensitivity=data.touch.get("tilt_gain",2)/2.0
	drive.prefs.dead=data.touch.get("tilt_dead",.1)
	drive.prefs.zero=data.touch.get("tilt_zero",0)
	drive.setup(data,path)
	index=level if preview else int(drive.wallet.track)
	hud=preload("res://runtime/race_ui.gd").new()
	hud.game=self
	add_child(backdrop)
	add_child(hud)
	add_child(overlay)
	load_area(index)
	set_mode("menu")
	if not OS.has_feature("web") and preload("res://runtime/lan_config.gd").enabled(data):
		net=preload("res://runtime/race_lan.gd").new()
		add_child(net)
		net.setup(self)

func load_area(number):
	if road:
		remove_child(road)
		road.queue_free()
	index=number
	var a=data.levels[index]
	drive.bind_area(a)
	drive.distance=0
	drive.vertical=0
	drive.jump_y=0
	drive.lane=0
	drive.actors=[]
	drive.turn=0
	road=Road.new()
	add_child(road)
	road.build(data,root,index,drive)

func inform(msg,duration=1.6):
	notice=msg
	ttl=duration

func set_mode(next):
	mode=next
	backdrop.build(data,root,next,Callable(),true)
	overlay.build(data,root,next,command)
	held.clear()
	hud.buttons.clear()
	hud.queue_redraw()
	if is_instance_valid(motor): motor.stream_paused=mode!="play"
	if next=="menu": audio.music("ruta")
	if next=="play": audio.music("")
	if next in ["win","lose"]: audio.music("")

func enter_stop():
	road.frame(0,"play")
	road.begin_visit()
	visit_clock=0
	ttl=0
	set_mode("visit")

func order(index):
	if net and net.active: net.order(index); return
	if mode!="diner": return
	if index>=0:
		if not drive.purchase(index):
			if drive.service.energy<100 and index<drive.service.menu.size(): event("saldo insuficiente")
			inform("Energía completa" if drive.service.energy>=100 else "Saldo insuficiente")
			return
		event("compra")
		event("recuperación")
		audio.play("premio")
	depart()

func depart():
	visit_clock=0
	ttl=0
	set_mode("departure")

func visit_step(dt):
	visit_clock+=dt
	if mode=="visit":
		var progress=minf(1,visit_clock/drive.service.enabled.sequence)
		road.visit_pose(progress)
		if progress>=1:
			road.inside()
			event("entrada local")
			set_mode("diner")
	elif mode=="departure":
		fade=minf(1,visit_clock/.32)
		if visit_clock>=.45:
			road.end_visit()
			event("salida local")
			drive.leave_stop()
			event("regreso")
			road.frame(0,"play")
			set_mode("play")
			inform("Regreso a la ruta   ·   Energía %d %%"%roundi(drive.service.energy))
	hud.queue_redraw()

func command(job):
	if net and (net.active or job=="lan/open"):
		net.command(job)
		return
	if mode in ["visit","departure"]: return
	if mode=="diner":
		if job=="leave": order(-1)
		elif job.begins_with("meal/") and job.get_slice("/",1).is_valid_int(): order(job.get_slice("/",1).to_int())
		return
	match job:
		"inventory": inform("Inventario · %d"%items)
		"start","restart","continue":
			if job=="continue": index=int(drive.wallet.track)
			if mode=="win" and job=="restart" and upcoming>=0:
				index=upcoming
			else:
				flow=Flow.new()
				points=0
				items=0
				if data.get("sequence") and index==0:
					var first=flow.resolve(data,values(),index,true)
					if first>=0 and first<data.levels.size(): index=first
			upcoming=-1
			load_area(index)
			if job=="continue": drive.resume(data.levels[index],index)
			else: drive.start(data.levels[index],index)
			if not is_instance_valid(motor): motor=audio.play("motor")
			set_mode("play")
			inform(" · ".join(flow.messages) if flow.messages else "Pasa cerca para ganar dinero")
			flow.messages.clear()
			if drive.service.active>=0: enter_stop()
			event("inicio")
			event("entrada")
			print("Noel play | ",data.levels[index].name," | Carreras")
		"prev": hud.page=maxi(0,hud.page-1)
		"next": hud.page+=1
		"play": set_mode("play")
		"pause":
			if mode=="paused": set_mode("play")
			elif mode=="play":
				drive.suspend()
				set_mode("paused")
		"menu","finish":
			if job=="finish": drive.checkpoint={}
			elif mode=="play": drive.suspend()
			drive.save()
			load_area(index)
			set_mode("menu")
		"new":
			if drive.wallet.runs: set_mode("reset")
			else: set_mode("tracks")
		"reset":
			var fresh=Drive.new()
			drive.wallet=fresh.wallet
			drive.checkpoint={}
			drive.save()
			index=0
			load_area(0)
			set_mode("tracks")
		"tracks","garage","settings","map":
			origin_screen=mode
			set_mode(job)
		"back": set_mode("paused" if origin_screen=="paused" else "menu")
		"turbo":
			if mode=="play" and drive.boost(): print("Noel racing | turbo · ",drive.service.boost_count)
		"jump":
			if mode=="play" and drive.jump(): print("Noel racing | salto")
		"auto","tilt":
			drive.prefs[job]=not drive.prefs[job]
			drive.save()
		"calibrate":
			drive.prefs.zero=tilt()
			drive.save()
			inform("Posición neutra guardada" if Input.get_accelerometer().length()>1 else "Sin sensor · usa los botones")
		"exit":
			drive.save()
			if preview: leave_editor.emit()
			else: get_tree().quit()
		_:
			if job.begins_with("track"):
				index=job.get_slice("/",1).to_int()
				command("start")
			elif job.begins_with("buy"):
				var i=job.get_slice("/",1).to_int()
				if drive.buy(i):
					audio.play("premio")
					road.refresh_car()
					inform(Drive.PARTS[i]+" · mejora instalada")
				else: inform("Saldo insuficiente o nivel máximo")
			elif "/" in job:
				var k=job.get_slice("/",0)
				drive.prefs[k]=clampf(drive.prefs[k]+job.get_slice("/",1).to_float(),.2 if k=="sensitivity" else 0,4 if k=="sensitivity" else .5)
				drive.save()
	hud.queue_redraw()

func tilt():
	return clampf(Input.get_accelerometer().x/9.81,-1,1)

func _input(e):
	if not hud: return
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1):
		var id=e.index if e is InputEventScreenTouch else -1
		held.erase(id)
		if e.pressed:
			var action=hud.hit(e.position)
			if action in ["left","right","forward","backward"]:
				held[id]=action
				if action in ["left","right"] and e is InputEventScreenTouch: print("Noel racing | dirección ",action)
			elif action: command(action)
	if e is InputEventKey and e.pressed and not e.echo:
		if net and net.active and mode in ["lan","garage","lanboard"]:
			if e.keycode==KEY_ESCAPE: command("lan/back" if mode=="garage" else "lan/leave")
			return
		if mode=="diner":
			if e.keycode in [KEY_ESCAPE,KEY_ENTER]: order(-1)
			elif e.keycode>=KEY_1 and e.keycode<=KEY_6: order(e.keycode-KEY_1)
			return
		if e.keycode==OS.find_keycode_from_string(data.keys.pause): command("pause" if mode in ["play","paused"] else "menu")
		elif e.keycode==OS.find_keycode_from_string(data.keys.jump): command("jump")
		elif e.keycode==OS.find_keycode_from_string(data.keys.sprint): command("turbo")
		elif e.keycode==KEY_ENTER and mode!="play": command("start")
	if e is InputEventJoypadButton and e.pressed:
		if mode=="diner" and e.button_index==JOY_BUTTON_B: command("leave")
		if e.button_index==JOY_BUTTON_X: command("turbo")
		if e.button_index==JOY_BUTTON_A: command("jump" if mode=="play" else "start")
		if e.button_index==JOY_BUTTON_START: command("pause")

func down(action):
	return Input.is_key_pressed(OS.find_keycode_from_string(data.keys[action]))

func _physics_process(dt):
	if not road: return
	ttl-=dt
	if net and net.active:
		net.tick(dt)
		return
	if mode in ["visit","diner","departure"]:
		visit_step(dt)
		return
	fade=maxf(0,fade-dt*3)
	if overlay.indicators: overlay.update_metrics({"Salud":drive.lives,"Vidas":drive.lives,"Dinero":drive.wallet.money,"Puntos":points,"Velocidad":roundi(drive.speed*3.6),"Distancia":int(drive.distance),"Nivel":drive.level()})
	if mode=="play":
		read_input()
		event("temporizador",dt)
		if flow.next_area>=0:
			var target=flow.next_area
			flow.next_area=-1
			load_area(target)
			drive.start(data.levels[index],index)
			event("entrada")
		if drive.lives<=0:
			set_mode("lose")
			return
		drive.advance(dt,steer,accelerating,braking)
		engine_audio()
		for signal_name in drive.events: feedback(signal_name)
		drive.events.clear()
		save_clock+=dt
		if save_clock>8:
			save_clock=0
			drive.suspend()
	if mode in ["play","menu","garage","tracks","settings","reset"]: road.frame(dt,mode)
	hud.queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and mode=="play": command("pause")

func values():
	return {"vidas":drive.lives,"salud":drive.lives,"puntos":points,"inventario":items,"poderes":drive.jumps}

func event(kind,dt=0.0):
	if net and net.active: return
	flow.money=drive.wallet.money
	flow.distance=drive.distance
	for item in flow.evaluate(data,kind,values(),dt):
		match item.action:
			"puntos": points+=int(item.value)
			"inventario": items=maxi(0,items+int(item.value))
			"vidas","curar": drive.lives=maxi(0,drive.lives+int(item.value))
			"mensaje": inform(item.message)
			"sonido": audio.play(item.sound)
			"poder": drive.charge=1.0; drive.jumps=3
	if flow.money!=drive.wallet.money:
		drive.wallet.money=flow.money
		drive.save()

func read_input():
	var active=held.values()
	steer=float(down("right") or "right" in active)-float(down("left") or "left" in active)
	accelerating=drive.prefs.auto or down("forward") or "forward" in active
	braking=down("back") or "backward" in active
	if Input.get_connected_joypads():
		var pad=Input.get_connected_joypads()[0]
		var analog=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
		if absf(analog)>data.touch.deadzone: steer=analog
		accelerating=accelerating or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.25
		braking=braking or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT)>.25
	if not steer and drive.prefs.tilt and Input.get_accelerometer().length()>1:
		var angle=tilt()-drive.prefs.zero
		if absf(angle)>drive.prefs.dead: steer=signf(angle)*(absf(angle)-drive.prefs.dead)*3*drive.prefs.sensitivity
	if accelerating and not braking and drive.speed==0: audio.play("acelerar")
	if braking and not last_brake and drive.speed>6: audio.play("freno")
	last_brake=braking

func engine_audio():
	motor.pitch_scale=.57+drive.speed/drive.max_speed()*1.15
	motor.volume_db=linear_to_db(data.volume*.19)

func feedback(event):
	trace.append(event)
	if trace.size()>40: trace.pop_front()
	road.effect(event)
	if event in ["turbo","turbo listo","agotamiento","salto","caída","estacionado","peatón","cruce"]: self.event(event)
	if event=="premio": self.event("adelantar")
	if event=="impacto": self.event("colisión")
	if event=="carga": self.event("poder")
	match event:
		"premio": inform("+ $%d   ·   ¡Al límite!"%drive.config.reward)
		"vida": inform("+1 vida   ·   + $%d"%drive.config.reward)
		"impacto":
			if OS.has_feature("mobile"): Input.vibrate_handheld(165)
			inform("Impacto   ·   %d vidas"%drive.lives)
		"estacionado":
			if not net or not net.active: enter_stop()
		"agotamiento":
			if not net or not net.active: set_mode("lose")
		"turbo listo": inform("Turbo listo   ·   3 impulsos")
		"cruce": inform("¡Atención! Peatón cruzando",2.15)
		"peatón": inform("Peatón   ·   Multa $%d"%drive.fine_paid,2.3)
		"perro": inform("Gasté $%d en el veterinario. ¡Más cuidado!"%drive.config.fine,2.5)
		"victoria" when not net or not net.active:
			self.event("salida")
			var target=flow.resolve(data,values(),index)
			upcoming=target if target>=0 and target<data.levels.size() else -1
			set_mode("win")
		"derrota" when not net or not net.active: set_mode("lose")
		"carga": inform("Nitrógeno listo   ·   3 saltos")
	var cue={"carga":"pulso","caída":"paso","vida":"cura","agotamiento":"derrota","peatón":"daño","cruce":"pulso","turbo listo":"pulso","estacionado":"cura"}.get(event,event)
	if cue in Audio.THEMES: audio.play(cue)
