extends Control
# Prototipo aislado: todavía no representa un proyecto NLS exportable.
const Rules = preload("res://runtime/chess_rules.gd")
const UI = preload("res://editor/ui.gd")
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
var thread: Thread
var generation = 0
var promotion_dialog: ConfirmationDialog
var promotion_choice = "q"
var pending_destination = -1

func setup():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var outer = MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: outer.add_theme_constant_override("margin_"+side,20)
	add_child(outer)
	var vertical = UI.column(outer)
	var top = UI.row(vertical)
	UI.action(top,"← Inicio",func():
		generation += 1
		if thread and thread.is_started(): thread.wait_to_finish()
		get_parent().landing())
	UI.stretch(UI.label(top,"Ajedrez 2D · Prototipo",24))
	UI.action(top,"Nueva partida",new_game)
	UI.choice(top,["Blanco y negro","Café y blanco","Verde y blanco"],"Café y blanco",func(value):
		theme_index = ["Blanco y negro","Café y blanco","Verde y blanco"].find(value)
		refresh())
	UI.choice(top,["Contra computadora","Dos jugadores en el mismo equipo"],"Contra computadora",func(value):
		ai_enabled = value == "Contra computadora"
		new_game())
	message = UI.label(vertical,"",16)
	var center = CenterContainer.new()
	UI.stretch(center,true)
	vertical.add_child(center)
	var grid = GridContainer.new()
	grid.columns = 8
	center.add_child(grid)
	for i in 64:
		var button = Button.new()
		button.custom_minimum_size = Vector2(68,68)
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
	refresh()

func new_game():
	generation += 1
	pending_destination = -1
	if thread and thread.is_started(): thread.wait_to_finish()
	game = Rules.new()
	selected = -1
	legal_moves = []
	busy = false
	refresh()

func refresh():
	if not message: return
	var status = game.status()
	message.text = ("Blancas" if game.turn == "w" else "Negras") + " · " + ("Computadora pensando…" if busy else status.capitalize())
	for i in 64:
		var tile: Button = tiles[i]
		var dark = (i/8+i%8)%2 == 1
		var c = Color(THEMES[theme_index][1 if dark else 0])
		if i == selected: c = Color("d7ae38")
		elif i in legal_moves: c = c.lerp(Color("78bd75"),0.65)
		for state in ["normal","hover","pressed"]: tile.add_theme_stylebox_override(state, UI.box(c.lightened(0.1) if state == "hover" else c,0,0))
		var piece: String = game.board[i]
		tile.text = PIECES.get(piece, "")
		tile.add_theme_color_override("font_color",Color("182028") if game.color(piece) == "b" else Color("ffffff"))
		tile.add_theme_color_override("font_outline_color",Color("ffffff") if game.color(piece) == "b" else Color("15191c"))
		tile.add_theme_constant_override("outline_size",2)

func select_square(index: int):
	if busy or game.status() in ["jaque mate","ahogado"]: return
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
	if not game.play(selected,index,promotion): return
	selected = -1
	legal_moves = []
	refresh()
	if ai_enabled and game.turn == "b" and not game.all_moves().is_empty():
		busy = true
		refresh()
		thread = Thread.new()
		thread.start(computer_move.bind(game.clone(), generation))

# Evaluación deliberadamente sencilla mientras se integra y mide Stockfish.
func computer_move(snapshot, run_generation):
	var best = []
	var best_score = -999999
	var values = {"p":100,"n":320,"b":330,"r":500,"q":900,"k":0}
	var moves = snapshot.all_moves()
	moves.shuffle()
	for move in moves:
		var target: String = snapshot.board[move[1]]
		var score: int = values.get(target.to_lower(),0)
		var next = snapshot.clone()
		next.apply_unchecked(move[0],move[1],"q")
		if next.in_check("w"): score += 20
		if next.attacked(move[1],"w"): score -= int(values.get(snapshot.board[move[0]].to_lower(),0)*0.7)
		if score > best_score:
			best_score = score
			best = move
	call_deferred("computer_done",best,run_generation)

func computer_done(move, run_generation):
	if thread and thread.is_started(): thread.wait_to_finish()
	if run_generation != generation: return
	if move.size() == 2: game.play(move[0],move[1])
	busy = false
	refresh()
