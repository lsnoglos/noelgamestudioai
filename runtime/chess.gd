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
	top.add_child(quality_menu)
	claim=button(top,"Reclamar tablas",func():
		ended=true
		refresh())
	message=Label.new()
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	vertical.add_child(message)
	var center=CenterContainer.new()
	center.size_flags_vertical=SIZE_EXPAND_FILL
	vertical.add_child(center)
	grid=GridContainer.new()
	grid.columns=8
	for key in ["h_separation","v_separation"]: grid.add_theme_constant_override(key,0)
	center.add_child(grid)
	center.resized.connect(resize_board)
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["DejaVu Sans","Segoe UI Symbol","Noto Sans Symbols 2"])
	for i in 64:
		var button = Button.new()
		button.add_theme_font_override("font",font)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size",40)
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
	print("Ajedrez LR listo · ",PROFILES[profile])
	refresh()

func new_game():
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
	var status = game.status()
	claim.visible=status.begins_with("tablas reclamables") and not ended and not busy
	if status in ["jaque mate","ahogado"] or status.begins_with("tablas por"): ended=true
	var who="Blancas" if game.turn=="w" else "Negras"
	var cpu="Stockfish" if engine.process else "Motor básico"
	message.text=who+" · "+status+"   /   "+(cpu if ai_enabled else "Dos jugadores")
	message.text+=" · "+PROFILES[profile]
	if ended: message.text="Fin · "+status+(" · Ganan "+("negras" if game.turn=="w" else "blancas") if status=="jaque mate" else "")
	if paused: message.text="Pausa"
	for i in 64:
		var tile: Button = tiles[i]
		var dark = (i/8+i%8)%2 == 1
		var c = Color(THEMES[theme_index][1 if dark else 0])
		if i == selected: c = Color("d7ae38")
		elif i in legal_moves: c = c.lerp(Color("78bd75"),0.65)
		for state in ["normal","hover","pressed"]:
			var box=StyleBoxFlat.new()
			box.bg_color=c.lightened(.1) if state=="hover" else c
			tile.add_theme_stylebox_override(state,box)
		var piece: String = game.board[i]
		tile.text = PIECES.get(piece, "")
		tile.add_theme_color_override("font_color",Color("182028") if game.color(piece) == "b" else Color("ffffff"))
		tile.add_theme_color_override("font_outline_color",Color("ffffff") if game.color(piece) == "b" else Color("15191c"))
		tile.add_theme_constant_override("outline_size",2)

func select_square(index: int):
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
	var victim=tiles[capture].text
	if not game.play(src,dst,promotion): return
	moves.append(game.notation(src)+game.notation(dst)+(promotion if pawn and dst/8 in [0,7] else ""))
	busy=true
	selected=-1
	legal_moves=[]
	flight=tiles[src].duplicate(0)
	flight.mouse_filter=MOUSE_FILTER_IGNORE
	flight.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	add_child(flight)
	var origin=tiles[src].global_position
	var target=tiles[dst].global_position
	tiles[src].text=""
	animation=create_tween()
	animation.tween_method(func(t):
		flight.global_position=origin.lerp(target,t)-Vector2(0,sin(t*PI)*flight.size.y*.46),0.0,1.0,move_time)
	animation.tween_callback(func():
		flight.queue_free()
		if victim: fragments(tiles[capture],victim)
		busy=false
		refresh()
		if not ended and ai_enabled and game.turn=="b":
			busy=true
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
		clip.add_child(shard)
		shard.position=(tile.size-shard.size)*.5-offset
		var t=create_tween().set_parallel()
		t.tween_property(clip,"position",clip.position+Vector2.RIGHT.rotated(i*2.4)*tile.size.x*.85,.35)
		t.tween_property(clip,"modulate:a",0.0,.35)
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
