extends Node
## LAN combat presentation. The room and authoritative field are independent of the UI.
const Room=preload("res://runtime/combat_room.gd")
const Field=preload("res://runtime/combat_field.gd")
const State=preload("res://runtime/combat_state.gd")
const C=preload("res://runtime/capsules.gd")
var game
var room=Room.new()
var field
var active=false
var overlay=false
var panel:PanelContainer
var body:VBoxContainer
var nick:LineEdit
var ip:LineEdit
var status:Label
var roster:Label
var choices:OptionButton
var found:OptionButton
var host_button:Button
var join_button:Button
var ready_button:Button
var start_button:Button
var resume_button:Button
var leave_button:Button
var next_button:Button
var seq=0
var packet=0
var since_input=0.0
var since_state=0.0
var since_ui=0.0
var selected_weapon=0
var last_board=""
var last_found=""
var aim=Vector2.ZERO

func setup(view):
	game=view
	room.name="Room"
	add_child(room)
	room.setup(game.data.lan,Field.fingerprint(game.data,game.root),game.data.levels.size(),["jump","reload","weapon"])
	room.changed.connect(refresh)
	room.launched.connect(begin)
	room.ended.connect(lost)
	room.departed.connect(withdraw)
	room.arena_controls.connect(receive_input)
	room.action.connect(receive_action)
	room.snapshot.connect(sync)
	room.notification.connect(cue)
	build_ui()

func label(txt,size=16):
	var node=game.hud.label(body,txt,size)
	node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return node

func button(txt,fn):
	var node=Button.new()
	node.text=txt
	node.custom_minimum_size.y=38
	node.pressed.connect(fn)
	body.add_child(node)
	return node

func build_ui():
	panel=PanelContainer.new()
	panel.custom_minimum_size.x=310
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel",game.hud.skin(Color("102337f5"),14))
	game.hud.add_child(panel)
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",5)
	panel.add_child(body)
	label("ARENA  /  MULTIJUGADOR LAN",20)
	status=label("")
	nick=LineEdit.new()
	nick.placeholder_text="Nombre de jugador"
	nick.max_length=16
	nick.text="Jugador "+str(randi_range(100,999))
	body.add_child(nick)
	ip=LineEdit.new()
	ip.placeholder_text="IPv4 del anfitrión"
	ip.max_length=15
	body.add_child(ip)
	found=OptionButton.new()
	body.add_child(found)
	found.item_selected.connect(func(i):
		var address=found.get_item_metadata(i)
		if address is String: ip.text=address)
	host_button=button("Crear sala",func():room.open_host(nick.text.strip_edges(),game.index))
	join_button=button("Unirse por IP / sala",func():room.connect_to(nick.text.strip_edges(),ip.text.strip_edges()))
	choices=OptionButton.new()
	for a in game.data.levels: choices.add_item(a.name)
	body.add_child(choices)
	choices.item_selected.connect(func(i):room.send("choice",i))
	roster=label("")
	ready_button=button("Listo",func():
		if room.members.has(room.me): room.send("ready",not room.members[room.me][1]))
	start_button=button("Iniciar partida",func():
		if room.can_start(): room.send("begin"))
	resume_button=button("Continuar combate",func():show_board(false))
	next_button=button("Volver a sala",func():room.reopen())
	leave_button=button("Salir / cerrar sala",leave)
	panel.hide()

func open():
	if active: return
	active=true
	overlay=true
	game.set_mode("menu")
	game.hud.card.hide()
	game.hud.backdrop.hide()
	game.hud.widgets.hide()
	room.browse()
	refresh()

func refresh():
	if not active: return
	var browsing=room.phase=="browse"
	var lobby=room.phase=="lobby"
	var match_active=room.phase=="race"
	panel.visible=overlay
	for node in [nick,ip,found,host_button,join_button]: node.visible=browsing
	choices.visible=lobby
	choices.disabled=not room.hosting
	if lobby: choices.select(room.selection)
	ready_button.visible=lobby
	start_button.visible=lobby and room.hosting
	start_button.disabled=not room.can_start()
	resume_button.visible=match_active and field!=null and not field.complete
	next_button.visible=match_active and field!=null and field.complete and room.hosting
	roster.visible=lobby or match_active
	if lobby:
		var rows=[]
		for id in room.members:
			var m=room.members[id]
			rows.append(m[0]+(" (tú)" if id==room.me else "")+" · "+("Listo" if m[1] else "En espera"))
		roster.text="\n".join(rows)
		if room.members.has(room.me): ready_button.text="Quitar listo" if room.members[room.me][1] else "Listo"
		status.text="IP: "+room.address+" · "+str(room.members.size())+"/"+str(room.limit)
	elif not match_active:
		status.text=room.message if room.message else ("Buscando salas de la misma versión…" if browsing else "Conectando…")
	if browsing:
		var key=JSON.stringify(room.found.keys())
		if key!=last_found or found.item_count==0:
			last_found=key
			found.clear()
			found.add_item("Salas detectadas")
			found.set_item_metadata(0,"")
			for address in room.found:
				found.add_item(str(room.found[address][0])+" · "+address)
				found.set_item_metadata(found.item_count-1,address)
	if room.message: status.text=room.message
	if lobby and field:
		field=null
		game.load_area(room.selection)
		game.set_mode("menu")
		game.hud.card.hide()
		game.hud.backdrop.hide()
		game.hud.widgets.hide()
		overlay=true
		panel.show()
		resume_button.hide()
		next_button.hide()
	panel.reset_size()

func begin():
	game.difficulty=game.data.difficulties[1 if game.data.difficulties.size()>1 else 0]
	game.load_area(room.selection)
	field=Field.new()
	field.setup(game,room.members,room.me,room.hosting)
	if not field.actors.has(room.me):
		leave()
		return
	game.combat=field.actors[room.me].state
	game.combat_hud.state=game.combat
	aim=field.actors[room.me].aim
	game.yaw=aim.x
	game.pitch=aim.y
	selected_weapon=0
	seq=0
	packet=0
	since_input=0
	since_state=0
	game.health=100
	game.set_mode("play")
	show_board(false)

func show_board(value):
	overlay=value
	panel.visible=value
	game.hud.pad.reset()
	game.hud.pad.visible=not value
	game.combat_hud.visible=not value
	game.capture_pointer(not value and not game.hud.pad.touch)
	refresh()

func leave():
	if not active: return
	active=false
	room.close()
	field=null
	panel.hide()
	game.hud.backdrop.show()
	game.hud.widgets.show()
	game.load_area(game.start_area)
	game.combat_hud.state=game.combat
	game.set_mode("menu")

func lost(reason):
	leave()
	game.message(reason)

func withdraw(id):
	if field and room.hosting: field.withdraw(id)

func command(job):
	if job=="lan/open":
		open()
		return
	if not active: return
	if job=="menu":
		leave()
		return
	if room.phase!="race" or not field: return
	if job=="pause":
		if not field.complete: show_board(not overlay)
		return
	if overlay or field.complete: return
	match job:
		"jump": room.send("jump")
		"inventory","reload": room.send("reload")
		"switch_weapon":
			selected_weapon=(selected_weapon+1)%3
			room.send("weapon",selected_weapon)
		"weapon/0","weapon/1","weapon/2":
			selected_weapon=job.get_slice("/",1).to_int()
			room.send("weapon",selected_weapon)

func receive_input(id,sequence,move,look,flags):
	if room.hosting and field: field.input_frame(id,sequence,move,look,flags)

func receive_action(id,kind,value):
	if room.hosting and field: field.command(id,kind,value)

func sync(_sequence,state):
	if not field or room.hosting: return
	field.apply_snapshot(state)

func cue(kind,payload):
	if kind!="pulse" or not field or not payload is Array or payload.size()!=5: return
	if not payload[0] is int or not field.actors.has(payload[0]) or not payload[1] is Vector3 or not payload[2] is Vector3 or not payload[1].is_finite() or not payload[2].is_finite() or payload[1].distance_to(payload[2])>80 or not payload[3] is int or payload[3] not in [0,1,2] or not payload[4] is bool: return
	var local=payload[0]==room.me
	var state=field.actors[payload[0]].state
	var origin=payload[1]
	if local:
		state.recoil=1
		if is_instance_valid(game.combat_fx.glow): origin=game.combat_fx.glow.global_position
	if state.effects>0: game.combat_fx.pulse(game.world,origin,payload[2],Color(State.COLORS[payload[3]]),state.effects,payload[4])
	game.audio.play(Field.SOUNDS[payload[3]])

func host_step(dt):
	field.step(dt)
	for pulse in field.shots:
		for id in room.members: room.tell(id,"pulse",pulse)
	field.shots.clear()
	since_state+=dt
	if since_state<1.0/20: return
	since_state=0
	packet+=1
	var state=field.snapshot()
	for id in room.members: room.state_for(id,packet,state)

func tick(dt):
	since_ui+=dt
	if room.phase!="race" or not field:
		if since_ui>.4:
			since_ui=0
			refresh()
		return
	var row=field.actors.get(room.me)
	if not row: return
	var pad=game.hud.pad
	var move=Vector2.ZERO
	var flags=0
	if not overlay and not field.complete:
		move=pad.axis()
		aim.x=wrapf(aim.x-pad.look.x*game.data.touch.sensitivity,-PI,PI)
		aim.y=clampf(aim.y+pad.look.y*game.data.touch.sensitivity,-1.42,1.42)
		flags=int(pad.held.get("fire",false))+2*int(pad.held.get("sprint",false))
	pad.look=Vector2.ZERO
	since_input+=dt
	if since_input>=1.0/25:
		since_input=0
		seq+=1
		room.arena_frame(seq,move,aim,flags)
	if room.hosting: host_step(dt)
	else:
		row.state.recoil=maxf(0,row.state.recoil-dt*6)
		row.state.shield_flash=maxf(0,row.state.shield_flash-dt*3.5)
	game.yaw=aim.x
	game.pitch=aim.y
	game.health=row.health
	game.score=row.kills
	game.follow()
	game.combat_fx.update_view(game.combat,move.length()>.05,dt)
	game.combat_fx.weapon.visible=not overlay and row.dead<=0 and not field.complete
	game.combat_hud.health=row.health
	game.combat_hud.queue_redraw()
	var time=int(ceil(field.remaining))
	var scores="Azul %d  ·  Rojo %d"%[field.score_for(0),field.score_for(1)] if field.teams else "Bajas %d"%row.kills
	game.hud.status.text="%02d:%02d  ·  Salud %d  ·  %s"%[time/60,time%60,roundi(row.health),scores]
	if row.dead>0:
		game.hud.hint.text="Reaparición en %.1f s"%row.dead
		game.hud.hint.visible=not overlay
	else: game.hud.hint.hide()
	if field.complete and not overlay: show_board(true)
	if overlay and since_ui>.2:
		since_ui=0
		var board=[]
		var sorted_ids=field.ids.duplicate()
		sorted_ids.sort_custom(func(a,b):return field.actors[a].kills>field.actors[b].kills)
		for id in sorted_ids:
			if not field.actors.has(id): continue
			var actor=field.actors[id]
			board.append(actor.name+" · "+str(actor.kills)+"/"+str(actor.deaths)+(" · fuera" if not actor.active else ""))
		roster.text="\n".join(board)
		status.text=("Fin de partida · " if field.complete else "Partida en curso · ")+scores
		refresh()
