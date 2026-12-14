extends Node
## The Racing adapter owns presentation and policy. Room never loads game data.
const Room=preload("res://runtime/lan.gd")
const Wire=preload("res://runtime/race_wire.gd")
const Field=Wire.Field
const D=Field.D
const Screen=preload("res://runtime/lan_ui.gd")
const CUES=["salto","caída","impacto","vida","premio","carga","turbo","turbo listo","perro","cruce","peatón","victoria","agotamiento","derrota","estacionado"]
var room=Room.new()
var screen=Screen.new()
var field
var game
var solo
var solo_idx=0
var active=false
var names=[]
var ids=[]
var slot=0
var board=[]
var position_in_race=0
var clock=-Field.CLOCK
var complete=false
var standings_open=false
var input_id=0
var packet_id=0
var refresh=0.0
var since_input=0.0
var current=[]
var prev=[]
var fraction=1.0
var last_stop=-1
var ordering=false

func setup(view):
	game=view
	room.name="Room"
	add_child(room)
	room.setup(game.data.lan,Field.fingerprint(game.data),game.data.levels.size(),["jump","boost","meal","buy"])
	room.changed.connect(room_changed)
	room.launched.connect(begin)
	room.ended.connect(lost)
	room.departed.connect(withdraw)
	room.controls.connect(controls)
	room.action.connect(action)
	room.snapshot.connect(sync)
	room.notification.connect(notify)
	screen.setup(self)

func open():
	if active: return
	active=true
	solo=game.drive
	solo_idx=game.index
	game.drive=D.new()
	game.drive.setup(game.data,"")
	game.drive.prefs=solo.prefs.duplicate()
	game.load_area(solo_idx)
	game.set_mode("lan")
	room.browse()
	print("Noel LAN | buscar")

func leave():
	if not active: return
	room.close()
	active=false
	game.fade=0
	game.ttl=0
	game.drive=solo
	game.load_area(solo_idx)
	game.set_mode("menu")
	field=null
	current.clear()
	prev.clear()
	screen.layout()

func lost(reason):
	leave()
	open()
	room.warn_user(reason)

func room_changed():
	if not active: return
	screen.layout()
	if room.phase!="lobby": return
	if room.hosting:
		if not field:
			field=Field.new()
			field.setup(game.data)
		field.lobby(room.members,room.selection)
		if room.can_start(): print("Noel LAN | todos listos")
		elif room.members.size()==1: print("Noel LAN | sala")
		elif room.members.keys().any(func(id):return id!=1 and room.members[id][1]): print("Noel LAN | invitado listo")
	if game.index!=room.selection or game.mode not in ["lan","garage"]:
		game.drive.rivals=[]
		game.load_area(room.selection)
	if game.mode!="garage": game.set_mode("lan")
	if room.hosting:
		for id in room.members: send_wallet(id)
	screen.layout()

func send_wallet(id):
	var d=field.drivers[id].drive
	room.tell(id,"wallet",[d.wallet.money,d.wallet.parts.duplicate()])

func begin():
	if not active: return
	ids=room.members.keys()
	ids.sort()
	names=ids.map(func(id):return room.members[id][0])
	slot=ids.find(room.me)
	board=[]
	standings_open=false
	complete=false
	ordering=false
	last_stop=-1
	clock=-Field.CLOCK
	position_in_race=slot+1
	packet_id=0
	input_id=0
	since_input=1
	refresh=0
	prev=[]
	current=[]
	var d=game.drive
	d.rivals=[]
	d.start(game.data.levels[room.selection],room.selection,room.epoch,false)
	d.lane=(slot-(ids.size()-1)*.5)*3
	game.load_area(room.selection)
	d.lane=(slot-(ids.size()-1)*.5)*3
	if not is_instance_valid(game.motor): game.motor=game.audio.play("motor")
	game.ttl=0
	game.fade=0
	game.set_mode("play")
	if room.hosting: field.start(room.members,room.selection,room.epoch)
	print("Noel LAN | salida | ",names.size()," | ",room.selection)

func withdraw(id):
	if room.phase=="race" and field:
		field.withdraw(id)
		for user in room.members: room.tell(user,"left",id)

func controls(id,seq,turn,flags):
	if field and room.phase=="race": field.input_frame(id,seq,turn,flags)

func action(id,kind,value):
	if not field or not room.members.has(id): return
	if room.phase=="lobby":
		if kind!="buy" or room.members[id][1]: return
		if field.drivers[id].drive.buy(value): send_wallet(id)
		else: room.tell(id,"unavailable",0)
		return
	if room.phase!="race" or kind=="buy": return
	var accepted=field.command(id,kind,value)
	if kind=="meal":
		var d=field.drivers[id].drive
		room.tell(id,"order",[accepted,value,d.wallet.money,d.service.energy])

func notify(kind,payload):
	if not active: return
	if kind=="wallet" and room.phase=="lobby":
		if not payload is Array or payload.size()!=2 or not D.V.finite(payload[0],0,1e10) or not payload[1] is Array or payload[1].size()!=D.CAPS.size(): return
		for i in D.CAPS.size():
			if not payload[1][i] is int or payload[1][i]<0 or payload[1][i]>D.CAPS[i]: return
		game.drive.wallet.money=int(payload[0])
		game.drive.wallet.parts=payload[1]
		game.road.refresh_car()
	elif kind=="unavailable": game.inform("Saldo insuficiente o nivel máximo")
	elif kind=="cue" and room.phase=="race" and payload is Array and payload.size()==2 and payload[0] in CUES and D.V.finite(payload[1],0,10000):
		game.drive.fine_paid=int(payload[1])
		game.feedback(payload[0])
	elif kind=="left" and payload in ids: game.inform(names[ids.find(payload)]+" se desconectó")
	elif kind=="order" and ordering and game.mode=="diner" and payload is Array and payload.size()==4:
		if not payload[0] is bool or not payload[1] is int or payload[1]< -1 or payload[1]>5 or not D.V.finite(payload[2],0,1e10) or not D.V.finite(payload[3],0,100): return
		ordering=false
		if not payload[0]:
			game.inform("Compra no disponible. Revisa saldo y energía.")
			return
		game.drive.wallet.money=int(payload[2])
		game.drive.service.energy=payload[3]
		if payload[1]>=0: game.audio.play("premio")
		game.depart()

func order(index):
	if game.mode!="diner" or ordering or index< -1 or index>5: return
	ordering=true
	room.send("meal",index)

func command(job):
	if job=="lan/open": open(); return
	if not active: return
	if job=="lan/leave": leave(); return
	if game.mode=="diner":
		if job=="leave": order(-1)
		elif job.begins_with("meal/"): order(job.get_slice("/",1).to_int())
		return
	if room.phase=="race":
		if job=="lan/again" and room.hosting and complete: room.reopen()
		elif game.mode=="play":
			if job in ["pause","map"]: standings_open=not standings_open; game.held.clear()
			elif not standings_open and job in ["jump","turbo"]: room.send("boost" if job=="turbo" else "jump")
		return
	if room.phase=="browse":
		var user=screen.nick.text.strip_edges()
		if job=="lan/host": room.open_host(user,game.index)
		elif job=="lan/connect": room.connect_to(user,screen.ip.text.strip_edges())
		elif job.begins_with("lan/ip/"): room.connect_to(user,job.get_slice("/",2))
	elif room.phase=="lobby":
		if game.mode=="garage":
			if job.begins_with("buy/"): room.send("buy",job.get_slice("/",1).to_int())
			elif job in ["menu","tracks","lan/back"]: game.set_mode("lan")
			return
		match job:
			"lan/ready": room.send("ready",not room.members[room.me][1])
			"lan/next","lan/prev":
				if room.hosting: room.send("choice",posmod(room.selection+(1 if job=="lan/next" else -1),room.choices))
			"lan/start":
				if room.can_start(): room.send("begin")
				else: room.warn_user("Se necesitan dos jugadores y todos listos.")
			"lan/shop":
				if not room.members[room.me][1]: game.set_mode("garage")
				else: room.warn_user("Quita Listo para entrar al taller.")

func host_step(dt):
	field.step(dt)
	for id in room.members:
		var d=field.drivers[id].drive
		for cue in d.events: room.tell(id,"cue",[cue,d.fine_paid])
		d.events.clear()
	refresh-=dt
	if refresh>0 and not (field.complete and not complete): return
	refresh=.45 if field.complete else Wire.STEP/60.0
	packet_id+=1
	for id in room.members: room.state_for(id,packet_id,Wire.encode(field,id))

func sync(_seq,body):
	var d=game.drive
	if not active or room.phase!="race" or not names or not Wire.valid(body,names.size(),d): return
	prev=current
	current=body
	clock=body[0]
	complete=body[1]
	board=Wire.standings(body[2],names)
	position_in_race=1+board.find_custom(func(r):return r.slot==slot)
	Wire.apply_stats(body,d)
	fraction=1.0 if not prev or complete else 0.0
	var offset=slot*Wire.STRIDE
	var stop=int(body[2][offset+7])
	if body[2][offset+8]!=Field.PLAYING:
		standings_open=true
		if game.mode!="lanboard": game.set_mode("lanboard")
	elif stop>=0 and stop!=last_stop and game.mode=="play":
		last_stop=stop
		standings_open=false
		d.service.active=stop
		fraction=1
		present(0)
		game.enter_stop()

func present(dt):
	if not current: return
	fraction=minf(1,fraction+dt*60/Wire.STEP)
	var d=game.drive
	var values=current[2]
	d.rivals.clear()
	for n in names.size():
		var i=n*Wire.STRIDE
		var at=values[i]
		var lane=values[i+1]
		var y=values[i+4]
		if fraction<1:
			at=lerpf(prev[2][i],at,fraction)
			lane=lerpf(prev[2][i+1],lane,fraction)
			y=lerpf(prev[2][i+4],y,fraction)
		if n==slot:
			d.distance=at
			d.lane=lane
			d.speed=values[i+2]
			d.turn=values[i+3]
			d.jump_y=y
			d.vertical=values[i+5]
			d.service.boost_left=values[i+6]
		elif values[i+8]==Field.PLAYING:
			d.rivals.append({"slot":n,"name":names[n],"at":at,"lane":lane,"jump":y,"turn":values[i+3],"tilt":values[i+5],"boost":values[i+6]>0,"stop":values[i+7]>=0,"parts":values.slice(i+10,i+14)})
	Wire.scenery(current,d)

func tick(dt):
	if room.phase!="race":
		if game.mode=="garage": game.road.frame(dt,"garage")
		elif game.mode=="lan": game.road.frame(dt,"menu")
		screen.layout()
		game.hud.queue_redraw()
		return
	var driving=game.mode=="play" and not standings_open
	if driving: game.read_input()
	since_input+=dt
	if since_input>=1.0/25 and game.mode!="lanboard":
		since_input=0
		input_id+=1
		room.input_frame(input_id,game.steer if driving else 0.0,(int(game.accelerating)+2*int(game.braking)) if driving else 2)
	if room.hosting: host_step(dt)
	if game.mode in ["visit","diner","departure"]:
		game.visit_step(dt)
		return
	game.fade=maxf(0,game.fade-dt*3)
	present(dt)
	if game.mode=="play":
		game.engine_audio()
		game.road.frame(dt,"play")
	game.hud.queue_redraw()
