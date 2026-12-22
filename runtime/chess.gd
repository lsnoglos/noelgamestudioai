extends Control
const Rules = preload("res://runtime/chess_rules.gd")
var engine=preload("res://runtime/chess_engine.gd").new()
var moves=[]
var level=5
var paused=false
var ended=false
var claim
var grid
var flight
var animation
var waiting=false

func command(key):
	if key=="pause":
		paused=not paused
		if animation and animation.is_valid():
			if paused: animation.pause()
			else: animation.play()
		refresh()
	else: new_game()

var profile=1
var previous_fps=0
var effect_count=8
var move_time=.25
const PROFILES=["Automático","Básico","Equilibrado","Alto"]

func quality(choice):
	var ram=OS.get_memory_info().get("physical",0)
	profile=choice
	if choice==0:
		profile=1 if ram<=3200000000 or OS.get_processor_count()<=4 else (2 if ram<=5500000000 else 3)
	effect_count=[0,4,8,12][profile]
	move_time=[0,.18,.23,.28][profile]
	engine.hash_mb=[0,4,8,16][profile]
	engine.think_ms=[0,250,350,450][profile]
	if OS.get_name()=="Android": Engine.max_fps=[0,30,45,60][profile]
	if message: refresh()

func _exit_tree():
	if OS.get_name()=="Android": Engine.max_fps=previous_fps
	engine.close()

func _process(_delta):
	if peer: network()
	if wood and wood.visible:
		wood.global_position=grid.global_position-Vector2(0,grid.size.y/8)
		wood.size=grid.size*Vector2(1,1.125)
	if paused or not waiting: return
	var result=engine.poll()
	if result:
		var src=game.square(result.left(2))
		var dst=game.square(result.substr(2,2))
		if dst in game.legal(src):
			waiting=false
			commit_move(src,dst,result[4] if result.length()==5 else "q")
			return
		engine.close()
	if not engine.process:
		waiting=false
		computer_move(game.clone())

func button(parent,title,action):
	var b=Button.new()
	b.text=title
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func resize_board():
	var side=maxi(12,int(min(grid.get_parent().size.x,grid.get_parent().size.y)/8))
	for tile in tiles:
		tile.custom_minimum_size=Vector2.ONE*side
		tile.add_theme_font_size_override("font_size",int(side*.68))

const PIECES = {"K":"♔","Q":"♕","R":"♖","B":"♗","N":"♘","P":"♙","k":"♚","q":"♛","r":"♜","b":"♝","n":"♞","p":"♟"}
const THEMES = [["f2f0e8","363b41"],["f3e2c2","8b5e3c"],["f2f2da","56835b"]]
var game = Rules.new()
var selected = -1
var legal_moves = []
var tiles = []
var message: Label
var theme_index = 1
var ai_enabled = true
var busy = false


var promotion_dialog: ConfirmationDialog
var promotion_choice = "q"
var pending_destination = -1

func setup(data={},_root="",_idx=0,_mobile=false):
	var options=data.get("chess",{"palette":1,"cpu":true,"level":5})
	theme_index=int(options.palette)
	level=int(options.level)
	ai_enabled=options.cpu
	previous_fps=Engine.max_fps
	var prefs=ConfigFile.new()
	prefs.load("user://chess_quality.cfg")
	var choice=clampi(int(prefs.get_value("mobile","quality",0)),0,3)
	quality(choice)
	if ai_enabled: engine.launch()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer = MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: outer.add_theme_constant_override("margin_"+side,20)
	add_child(outer)
	var vertical=VBoxContainer.new()
	outer.add_child(vertical)
	var top=HFlowContainer.new()
	vertical.add_child(top)
	button(top,"Nueva partida",new_game)
	if OS.get_name()=="Windows" and not FileAccess.file_exists("user://stockfish18.exe"):
		button(top,"Instalar Stockfish 18",install_engine)
	var palette=OptionButton.new()
	for title in ["Blanco y negro","Café y blanco","Verde y blanco"]: palette.add_item(title)
	palette.select(theme_index)
	palette.item_selected.connect(func(i):
		theme_index=i
		refresh())
	top.add_child(palette)
	var rival=OptionButton.new()
	rival.add_item("Dos jugadores")
	for i in 11: rival.add_item("Nivel "+str(i+1))
	rival.select(level+1 if ai_enabled else 0)
	rival.item_selected.connect(func(i):
		ai_enabled=i>0
		level=maxi(0,i-1)
		new_game())
	top.add_child(rival)
	var quality_menu=OptionButton.new()
	for item in PROFILES: quality_menu.add_item(item)
	quality_menu.select(choice)
	quality_menu.item_selected.connect(func(i):
		quality(i)
		prefs.set_value("mobile","quality",i)
		prefs.save("user://chess_quality.cfg"))
	var settings=AcceptDialog.new()
	settings.title="Configuración"
	add_child(settings)
	var panel=VBoxContainer.new()
	settings.add_child(panel)
	button(top,"⚙ Ajustes",func(): settings.popup_centered(Vector2i(340,260)))
	var info=Label.new()
	info.text="Calidad visual y rendimiento\nBásico · 30 FPS, menos fragmentos\nEquilibrado · 45 FPS, sombras 3D\nAlto · 60 FPS, bordes suaves en 3D\nAutomático · según el dispositivo"
	panel.add_child(info)
	panel.add_child(quality_menu)
	var guide=CheckButton.new()
	guide.text="Mostrar destinos legales"
	guide.button_pressed=true
	panel.add_child(guide)
	guide.toggled.connect(func(on):
		hints=on
		refresh())
	var orbit=CheckButton.new()
	orbit.text="Giro al capturar en 3D"
	orbit.button_pressed=cinematic
	panel.add_child(orbit)
	orbit.toggled.connect(func(on): cinematic=on)
	button(top,"2D / 3D",func():
		if busy: return
		if not wood:
			wood=preload("res://runtime/chess_wood.gd").new()
			add_child(wood)
			wood.setup()
		else: wood.visible=not wood.visible
		refresh())
	if not OS.has_feature("web"):
		var address=LineEdit.new()
		address.placeholder_text="IP del anfitrión"
		panel.add_child(address)
		button(panel,"Crear sala LAN · blancas",func():
			settings.hide()
			connect_lan(""))
		button(panel,"Unirse con IP · negras",func():
			if address.text.is_valid_ip_address():
				settings.hide()
				connect_lan(address.text))
	upper=Label.new()
	upper.add_theme_font_size_override("font_size",20)
	var line=HBoxContainer.new()
	vertical.add_child(line)
	face=preload("res://runtime/chess_face.gd").new()
	face.custom_minimum_size=Vector2(44,44)
	line.add_child(face)
	line.add_child(upper)
	claim=button(top,"Reclamar tablas",func():
		ended=true
		refresh())
	message=Label.new()
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	vertical.add_child(message)
	var center=CenterContainer.new()
	center.size_flags_vertical=SIZE_EXPAND_FILL
	vertical.add_child(center)
	lower=Label.new()
	lower.add_theme_font_size_override("font_size",20)
	vertical.add_child(lower)
	grid=GridContainer.new()
	grid.columns=8
	for key in ["h_separation","v_separation"]: grid.add_theme_constant_override(key,0)
	center.add_child(grid)
	center.resized.connect(resize_board)
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["DejaVu Sans","Segoe UI Symbol","Noto Sans Symbols 2"])
	upper.add_theme_font_override("font",font)
	lower.add_theme_font_override("font",font)
	for i in 64:
		var button = Button.new()
		button.add_theme_font_override("font",font)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",40)
		button.action_mode=BaseButton.ACTION_MODE_BUTTON_PRESS
		button.pressed.connect(select_square.bind(i))
		grid.add_child(button)
		tiles.append(button)
	promotion_dialog = ConfirmationDialog.new()
	promotion_dialog.title = "Elige una pieza"
	promotion_dialog.ok_button_text = "Promocionar"
	var choices = OptionButton.new()
	for item in ["Reina", "Torre", "Alfil", "Caballo"]: choices.add_item(item)
	choices.item_selected.connect(func(i): promotion_choice = ["q", "r", "b", "n"][i])
	promotion_dialog.add_child(choices)
	promotion_dialog.confirmed.connect(func():
		if pending_destination >= 0: finish_player_move(pending_destination, promotion_choice)
		pending_destination = -1)
	promotion_dialog.canceled.connect(func(): pending_destination = -1)
	add_child(promotion_dialog)
	resize_board.call_deferred()
	mobile_save=OS.get_name()=="Android" and _root=="res://"
	if mobile_save:
		restore_game()
		palette.select(theme_index)
		rival.select(level+1 if ai_enabled else 0)
	print("Ajedrez LR listo · ",PROFILES[profile])
	refresh()

func new_game(lan=false):
	saving=mobile_save and not lan
	if peer: peer.close()
	peer=null
	captured=["",""]
	mood="•‿•"
	last_status=""
	if saving: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	promotion_dialog.hide()
	pending_destination = -1
	engine.close()
	if ai_enabled: engine.launch()
	moves.clear()
	waiting=false
	ended=false
	paused=false
	if animation: animation.kill()
	if is_instance_valid(flight): flight.queue_free()
	game = Rules.new()
	selected = -1
	legal_moves = []
	busy = false
	refresh()

func refresh():
	if not message: return
	if last_status=="": last_status=game.status()
	var status=last_status
	claim.visible=not peer and status.begins_with("tablas reclamables") and not ended and not busy
	if status in ["jaque mate","ahogado"] or status.begins_with("tablas por"): ended=true
	var who="Blancas" if game.turn=="w" else "Negras"
	var cpu="Stockfish" if engine.process else "Motor básico"
	message.text=who+" · "+status+"   /   "+(cpu if ai_enabled else "Dos jugadores")
	message.text+=" · "+PROFILES[profile]
	if ended: message.text="Fin · "+status+(" · Ganan "+("negras" if game.turn=="w" else "blancas") if status=="jaque mate" else "")
	if paused: message.text="Pausa"
	if peer:
		message.text=("LAN · "+who+" · "+status) if connected else "Esperando conexión LAN…"
		if not connected and mine=="w":
			for ip in IP.get_local_addresses():
				if ip.begins_with("192.168.") or ip.begins_with("10."):
					message.text+=" "+ip
					break
	face.visible=ai_enabled
	face.mood="⊙○⊙" if ended and game.turn=="b" else mood
	face.queue_redraw()
	upper.text=("PC  " if ai_enabled else "Negras  ")+captured[1]
	lower.text="Blancas "+captured[0]
	var reverse=peer!=null and mine=="b"
	if reverse!=reversed_board:
		reversed_board=reverse
		for i in 64: grid.move_child(tiles[63-i if reverse else i],i)
	if reverse:
		upper.text="Blancas "+captured[0]
		lower.text="Negras "+captured[1]
	grid.modulate.a=0.0 if wood and wood.visible else 1.0
	if wood and wood.visible: wood.sync(game.board,selected,legal_moves if hints else [],profile,reverse)
	for i in 64:
		var tile: Button = tiles[i]
		var dark = (i/8+i%8)%2 == 1
		var c = Color(THEMES[theme_index][1 if dark else 0])
		if i == selected: c = Color("d7ae38")
		elif hints and i in legal_moves: c = c.lerp(Color("78bd75"),0.65)
		var piece: String = game.board[i]
		var key=piece+c.to_html()
		if tile.get_meta("paint","")==key and tile.text==PIECES.get(piece,""): continue
		tile.set_meta("paint",key)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var box=StyleBoxFlat.new()
			box.bg_color=c.lightened(.1) if state=="hover" else c
			tile.add_theme_stylebox_override(state,box)
		tile.text = PIECES.get(piece, "")
		for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]: tile.add_theme_color_override(state,Color("182028") if game.color(piece) == "b" else Color("ffffff"))
		tile.add_theme_color_override("font_outline_color",Color("ffffff") if game.color(piece) == "b" else Color("15191c"))
		tile.add_theme_constant_override("outline_size",2)

func select_square(index: int):
	if pending_destination>=0: return
	if peer and (not connected or game.turn!=mine): return
	if busy or ended or paused: return
	if index in legal_moves:
		var piece: String = game.board[selected]
		if piece.to_lower() == "p" and index / 8 in [0, 7]:
			pending_destination = index
			promotion_dialog.popup_centered(Vector2i(320, 150))
		else:
			finish_player_move(index, "q")
		return
	selected = index if game.color(game.board[index]) == game.turn else -1
	legal_moves = game.legal(selected)
	refresh()

func finish_player_move(index: int, promotion: String):
	commit_move(selected,index,promotion)

func commit_move(src,dst,promotion):
	var pawn=game.board[src].to_lower()=="p"
	var capture=dst
	if pawn and dst==game.ep: capture=src/8*8+dst%8
	var victim=PIECES.get(game.board[capture],"")
	var lost=game.board[capture]
	var mover=game.turn
	if not game.play(src,dst,promotion): return
	moves.append(game.notation(src)+game.notation(dst)+(promotion if pawn and dst/8 in [0,7] else ""))
	last_status=""
	if lost!="": captured[0 if mover=="w" else 1]+=victim
	if peer and mover==mine: peer.put_packet(moves.back().to_ascii_buffer())
	if saving and not peer: save_game()
	mood="•︵•" if game.in_check("b") else ("⊙○⊙" if lost!="" and mover=="w" else ("¬‿¬" if lost!="" else ("－.－" if level<2 else "•_•")))
	busy=true
	selected=-1
	legal_moves=[]
	flight=tiles[src].duplicate(0)
	flight.visible=not (wood and wood.visible)
	flight.mouse_filter=MOUSE_FILTER_IGNORE
	flight.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	add_child(flight)
	var origin=tiles[src].global_position
	var target=tiles[dst].global_position
	tiles[src].text=""
	var orbit=cinematic and victim!="" and wood!=null and wood.visible
	var duration=.76 if orbit else move_time
	animation=create_tween()
	animation.tween_method(func(t):
		if wood and wood.visible: wood.jump(src,dst,t,capture if orbit else -1)
		flight.global_position=origin.lerp(target,smoothstep(0,1,t))-Vector2(0,sin(t*PI)*flight.size.y*.38),0.0,1.0,duration)
	animation.tween_callback(func():
		flight.queue_free()
		if victim!="": fragments(tiles[capture],victim)
		busy=false
		refresh()

		if not ended and ai_enabled and game.turn=="b":
			busy=true
			if not victim and not game.in_check("b"): mood="•.o"
			waiting=true
			if engine.process: engine.search(moves,level)
			refresh())

func fragments(tile,glyph):
	var columns=3 if effect_count==12 else 2
	for i in effect_count:
		var shard=Label.new()
		shard.mouse_filter=MOUSE_FILTER_IGNORE
		shard.text=glyph
		shard.add_theme_font_override("font",tile.get_theme_font("font"))
		shard.add_theme_font_size_override("font_size",int(tile.size.y*.68))
		shard.modulate=tile.get_theme_color("font_color")
		var clip=Control.new()
		clip.mouse_filter=MOUSE_FILTER_IGNORE
		clip.clip_contents=true
		clip.size=tile.size/Vector2(columns,effect_count/columns)
		add_child(clip)
		var offset=Vector2(i%columns,i/columns)*clip.size
		clip.global_position=tile.global_position+offset
		var chip=ColorRect.new()
		chip.color=Color("ffc04e") if i%2 else Color("ea7940")
		chip.size=Vector2.ONE*tile.size.x*.17
		chip.mouse_filter=MOUSE_FILTER_IGNORE
		clip.add_child(chip)
		clip.add_child(shard)
		shard.reset_size()
		shard.position=(tile.size-shard.size)*.5-offset
		var t=create_tween().set_parallel()
		t.tween_property(clip,"position",clip.position+Vector2.RIGHT.rotated(i*2.4)*tile.size.x*1.15,.54)
		t.tween_property(clip,"modulate:a",0.0,.54)
		t.chain().tween_callback(clip.queue_free)

# Evaluación deliberadamente sencilla mientras se integra y mide Stockfish.
func computer_move(snapshot):
	var best = []
	var best_score = -999999
	var values = {"p":100,"n":320,"b":330,"r":500,"q":900,"k":0}
	var options = snapshot.all_moves()
	options.shuffle()
	for move in options:
		var target: String = snapshot.board[move[1]]
		var score: int = values.get(target.to_lower(),0)
		var next = snapshot.clone()
		next.apply_unchecked(move[0],move[1],"q")
		if next.in_check("w"): score += 20
		if next.attacked(move[1],"w"): score -= int(values.get(snapshot.board[move[0]].to_lower(),0)*0.7)
		if score > best_score:
			best_score = score
			best = move
	if level<10 and randf() < (10-level)*.09: best=options.pick_random()
	if best: commit_move(best[0],best[1],"q")

var downloading=false
func install_engine():
	if downloading: return
	downloading=true
	var request=HTTPRequest.new()
	add_child(request)
	request.timeout=180
	request.body_size_limit=200000000
	request.download_file="user://sf-"+str(get_instance_id())+".zip"
	message.text="Descargando Stockfish 18…"
	var url="https://github.com/official-stockfish/Stockfish/releases/download/sf_18/stockfish-windows-x86-64.zip"
	var ok=false
	if request.request(url)==OK:
		var response=await request.request_completed
		if response[0]==HTTPRequest.RESULT_SUCCESS and response[1]==200:
			ok=unpack_engine(request.download_file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(request.download_file))
	request.queue_free()
	downloading=false
	message.text="Stockfish instalado. Pulsa Nueva partida." if ok else "Falló la instalación. Puedes seguir con el motor básico."

func unpack_engine(path):
	if FileAccess.get_sha256(path)!="40cc975817e7eee270b03f354810d20956df565420d320f6dd37d454dc81a139": return false
	var zip=ZIPReader.new()
	if zip.open(path)!=OK: return false
	for entry in zip.get_files():
		if entry.get_file() not in ["stockfish-windows-x86-64.exe","stockfish.exe"]: continue
		var bytes=zip.read_file(entry)
		if bytes.is_empty(): return false
		var tmp=ProjectSettings.globalize_path("user://stockfish18.tmp")
		var out=FileAccess.open(tmp,FileAccess.WRITE)
		if not out: return false
		var written=out.store_buffer(bytes)
		out.close()
		return written and DirAccess.rename_absolute(tmp,ProjectSettings.globalize_path("user://stockfish18.exe"))==OK
	return false

var face
var mobile_save=false
var upper
var lower
var captured=["",""]
var mood="•‿•"
var last_status=""
var wood
var cinematic=true
var reversed_board=false
var hints=true
var saving=false
var SAVE="user://chess_match.json"
var peer
var mine="w"
var connected=false

func save_game():
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f: return
	f.store_string(JSON.stringify([moves,ai_enabled,level,theme_index]))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))

func decode(g,s):
	if not s is String or s.length() not in [4,5]: return []
	for j in [0,2]:
		if not "abcdefgh".contains(s[j]) or not "12345678".contains(s[j+1]): return []
	var a=g.square(s.left(2))
	var b=g.square(s.substr(2,2))
	var promo=g.board[a].to_lower()=="p" and b/8 in [0,7]
	if promo!=(s.length()==5) or (promo and not "qrnb".contains(s[4])): return []
	return [a,b,s[4] if promo else "q"]

func restore_game():
	saving=true
	if not FileAccess.file_exists(SAVE): return
	var state=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not state is Array or state.size()!=4 or not state[0] is Array or not state[1] is bool or typeof(state[2]) not in [TYPE_FLOAT,TYPE_INT] or typeof(state[3]) not in [TYPE_FLOAT,TYPE_INT]: return
	var g=Rules.new()
	var rows=["",""]
	for s in state[0]:
		var m=decode(g,s)
		if not m: return
		var victim=g.board[m[1]]
		if m[1]==g.ep and g.board[m[0]].to_lower()=="p": victim=g.board[m[0]/8*8+m[1]%8]
		var row=0 if g.turn=="w" else 1
		if not g.play(m[0],m[1],m[2]): return
		rows[row]+=PIECES.get(victim,"")
	game=g
	last_status=""
	moves=state[0]
	captured=rows
	ai_enabled=state[1]
	level=clampi(int(state[2]),0,10)
	theme_index=clampi(int(state[3]),0,2)
	refresh()
	if ai_enabled and not ended and game.turn=="b":
		busy=true
		waiting=true
		if engine.process: engine.search(moves,level)

func connect_lan(ip):
	var link=ENetMultiplayerPeer.new()
	var err=link.create_server(31876,1) if ip=="" else link.create_client(ip,31876)
	if err!=OK:
		message.text="No se pudo abrir la sala"
		return
	saving=false
	ai_enabled=false
	new_game(true)
	mine="w" if ip=="" else "b"
	connected=false
	peer=link
	peer.peer_connected.connect(func(id):
		connected=true
		peer.set_target_peer(id)
		refresh())
	peer.peer_disconnected.connect(func(_id): disconnect_lan.call_deferred())
	refresh()

func disconnect_lan():
	if peer: peer.close()
	peer=null
	ended=true
	message.text="Conexión perdida · Nueva partida para salir"

func network():
	peer.poll()
	if peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED:
		disconnect_lan()
		return
	if busy or paused or ended or not connected: return
	if peer.get_available_packet_count():
		var packet=peer.get_packet()
		if packet.size()>5 or game.turn==mine: return
		var m=decode(game,packet.get_string_from_ascii())
		if m and m[1] in game.legal(m[0]): commit_move(m[0],m[1],m[2])
