extends Node3D
const Drive=preload("res://runtime/drive.gd")
const Road=preload("res://runtime/road.gd")
const Audio=preload("res://runtime/audio.gd")
var drive=Drive.new()
var data
var root
var index=0
var road
var audio=Audio.new()
var motor
var hud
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
var origin_screen="menu"

func setup(project,folder,level=0,_touch=false):
	data=project.duplicate(true)
	root=folder
	start_area=level
	audio.project=data
	audio.folder=folder
	add_child(audio)
	var path="user://garage-"+data.racing.save_id+("-preview" if preview else "")+".json"
	drive.setup(data,path)
	index=level if preview else int(drive.wallet.track)
	hud=preload("res://runtime/race_ui.gd").new()
	hud.game=self
	add_child(hud)
	load_area(index)
	set_mode("menu")

func load_area(number):
	if road:
		remove_child(road)
		road.queue_free()
	index=number
	var a=data.levels[index]
	drive.car=Drive.player(a)
	drive.course=a.course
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
	held.clear()
	hud.buttons.clear()
	hud.queue_redraw()
	if is_instance_valid(motor): motor.stream_paused=mode!="play"
	if next=="menu": audio.music("ruta")
	if next=="play": audio.music("")
	if next in ["win","lose"]: audio.music("")

func command(job):
	match job:
		"start","restart","continue":
			if job=="continue": index=int(drive.wallet.track)
			load_area(index)
			drive.start(data.levels[index],index)
			if not is_instance_valid(motor): motor=audio.play("motor")
			set_mode("play")
			inform("Pasa cerca para ganar dinero")
			print("Noel play | ",data.levels[index].name," | Carreras")
		"prev": hud.page=maxi(0,hud.page-1)
		"next": hud.page+=1
		"play": set_mode("play")
		"pause":
			if mode=="paused": set_mode("play")
			elif mode=="play":
				drive.save()
				set_mode("paused")
		"menu","finish":
			drive.save()
			load_area(index)
			set_mode("menu")
		"new":
			if drive.wallet.runs: set_mode("reset")
			else: set_mode("tracks")
		"reset":
			var fresh=Drive.new()
			drive.wallet=fresh.wallet
			drive.save()
			index=0
			load_area(0)
			set_mode("tracks")
		"tracks","garage","settings","map":
			origin_screen=mode
			set_mode(job)
		"back": set_mode("paused" if origin_screen=="paused" else "menu")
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
			if preview: set_mode("menu")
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
			if action in ["left","right","forward","backward"]: held[id]=action
			elif action: command(action)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==OS.find_keycode_from_string(data.keys.pause): command("pause" if mode in ["play","paused"] else "menu")
		elif e.keycode==OS.find_keycode_from_string(data.keys.jump): command("jump")
		elif e.keycode==KEY_ENTER and mode!="play": command("start")
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_A: command("jump" if mode=="play" else "start")
		if e.button_index==JOY_BUTTON_START: command("pause")

func down(action):
	return Input.is_key_pressed(OS.find_keycode_from_string(data.keys[action]))

func _physics_process(dt):
	if not road: return
	ttl-=dt
	if mode=="play":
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
		if braking and not last_brake and drive.speed>6: audio.play("freno")
		last_brake=braking
		drive.advance(dt,steer,accelerating,braking)
		motor.pitch_scale=.57+drive.speed/drive.max_speed()*1.15
		motor.volume_db=linear_to_db(data.volume*.19)
		for event in drive.events:
			trace.append(event)
			if trace.size()>40: trace.pop_front()
			road.effect(event)
			match event:
				"premio": inform("+ $%d   ·   ¡Al límite!"%drive.config.reward)
				"vida": inform("+1 vida   ·   + $%d"%drive.config.reward)
				"impacto":
					if OS.has_feature("mobile"): Input.vibrate_handheld(165)
					inform("Impacto   ·   %d vidas"%drive.lives)
				"perro": inform("Gasté $%d en el veterinario. ¡Más cuidado!"%drive.config.fine,2.5)
				"victoria": set_mode("win")
				"derrota": set_mode("lose")
				"carga": inform("Nitrógeno listo   ·   3 saltos")
			audio.play({"carga":"pulso","caída":"paso","vida":"cura"}.get(event,event))
		drive.events.clear()
		save_clock+=dt
		if save_clock>8:
			save_clock=0
			drive.save()
	if mode in ["play","menu","garage","tracks","settings","reset"]: road.frame(dt,mode)
	hud.queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and mode=="play": command("pause")
