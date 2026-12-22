extends RefCounted
# Estado independiente de la presentación; letras mayúsculas blancas, minúsculas negras.
var board: Array = []
var turn := "w"
var rights := "KQkq"
var ep := -1
var halfmove := 0
var history: Array = []

func _init(fen := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"):
	if fen!="": load_fen(fen)

func load_fen(fen: String):
	var fields = fen.split(" ", false)
	board.clear()
	for c in fields[0]:
		if c == "/": continue
		if c.is_valid_int():
			for i in int(c): board.append("")
		else: board.append(c)
	turn = fields[1]
	rights = "" if fields[2] == "-" else fields[2]
	ep = square(fields[3]) if fields[3] != "-" else -1
	halfmove = int(fields[4]) if fields.size() > 4 else 0
	history.clear()
	history.append(position_key())

func square(s: String) -> int:
	return (8-int(s.substr(1,1)))*8 + s.unicode_at(0)-97

func color(p: String) -> String:
	if p == "": return ""
	return "w" if p == p.to_upper() else "b"

func opposite(c: String) -> String:
	return "b" if c == "w" else "w"

func position_key() -> String:
	# La casilla al paso solo distingue posiciones si existe una captura legal.
	var effective_ep = -1
	if ep >= 0:
		var origin_y = ep / 8 + (1 if turn == "w" else -1)
		for dx in [-1, 1]:
			var origin_x = ep % 8 + dx
			if origin_y < 0 or origin_y >= 8 or origin_x < 0 or origin_x >= 8: continue
			var origin = origin_y * 8 + origin_x
			var captured = origin_y * 8 + ep % 8
			if board[origin] != ("P" if turn == "w" else "p") or board[captured] != ("p" if turn == "w" else "P") or board[ep] != "": continue
			var saved = board.duplicate()
			board[ep] = board[origin]
			board[origin] = ""
			board[captured] = ""
			var permitted = not in_check(turn)
			board = saved
			if permitted:
				effective_ep = ep
				break
	return str(board) + turn + rights + str(effective_ep)

func attacked(pos: int, by: String) -> bool:
	var x = pos % 8
	var y = pos / 8
	var pawn_y = y + (1 if by == "w" else -1)
	for dx in [-1,1]:
		var px = x + dx
		if px >= 0 and px < 8 and pawn_y >= 0 and pawn_y < 8:
			if board[pawn_y*8+px] == ("P" if by == "w" else "p"): return true
	for d in [[1,2],[2,1],[-1,2],[-2,1],[1,-2],[2,-1],[-1,-2],[-2,-1]]:
		var nx = x+d[0]
		var ny = y+d[1]
		if nx >= 0 and nx < 8 and ny >= 0 and ny < 8:
			if board[ny*8+nx] == ("N" if by == "w" else "n"): return true
	for d in [[1,0],[-1,0],[0,1],[0,-1],[1,1],[1,-1],[-1,1],[-1,-1]]:
		var nx = x+d[0]
		var ny = y+d[1]
		var distance = 1
		while nx >= 0 and nx < 8 and ny >= 0 and ny < 8:
			var p: String = board[ny*8+nx]
			if p != "":
				if color(p) == by:
					var t = p.to_lower()
					var diagonal = d[0] != 0 and d[1] != 0
					if t == "q" or (t == "b" and diagonal) or (t == "r" and not diagonal) or (t == "k" and distance == 1): return true
				break
			nx += d[0]
			ny += d[1]
			distance += 1
	return false

func in_check(side: String) -> bool:
	var king = board.find("K" if side == "w" else "k")
	return king < 0 or attacked(king, opposite(side))

func pseudo(from: int) -> Array:
	var moves: Array = []
	var p: String = board[from]
	if p == "": return moves
	var side = color(p)
	var t = p.to_lower()
	var x = from % 8
	var y = from / 8
	if t == "p":
		var dy = -1 if side == "w" else 1
		var ny = y+dy
		if ny >= 0 and ny < 8:
			if board[ny*8+x] == "":
				moves.append(ny*8+x)
				if y == (6 if side == "w" else 1) and board[(y+dy*2)*8+x] == "": moves.append((y+dy*2)*8+x)
			for dx in [-1,1]:
				var nx = x+dx
				if nx >= 0 and nx < 8:
					var dest = ny*8+nx
					if (color(board[dest]) == opposite(side) and board[dest].to_lower() != "k") or (dest == ep and board[dest] == "" and board[y*8+nx] == ("p" if side == "w" else "P")): moves.append(dest)
	elif t == "n":
		for d in [[1,2],[2,1],[-1,2],[-2,1],[1,-2],[2,-1],[-1,-2],[-2,-1]]:
			var nx = x+d[0]
			var ny = y+d[1]
			if nx >= 0 and nx < 8 and ny >= 0 and ny < 8 and color(board[ny*8+nx]) != side and board[ny*8+nx].to_lower() != "k": moves.append(ny*8+nx)
	else:
		var dirs = []
		if t in ["r","q","k"]: dirs += [[1,0],[-1,0],[0,1],[0,-1]]
		if t in ["b","q","k"]: dirs += [[1,1],[1,-1],[-1,1],[-1,-1]]
		for d in dirs:
			var nx = x+d[0]
			var ny = y+d[1]
			while nx >= 0 and nx < 8 and ny >= 0 and ny < 8:
				var dest = ny*8+nx
				if color(board[dest]) == side: break
				if board[dest].to_lower() != "k": moves.append(dest)
				if board[dest] != "" or t == "k": break
				nx += d[0]
				ny += d[1]
		if t == "k" and from == (60 if side == "w" else 4) and not in_check(side):
			var row = 56 if side == "w" else 0
			var rook = "R" if side == "w" else "r"
			if rights.contains("K" if side == "w" else "k") and board[row+7] == rook and board[row+5] == "" and board[row+6] == "" and not attacked(row+5,opposite(side)) and not attacked(row+6,opposite(side)): moves.append(row+6)
			if rights.contains("Q" if side == "w" else "q") and board[row] == rook and board[row+1] == "" and board[row+2] == "" and board[row+3] == "" and not attacked(row+3,opposite(side)) and not attacked(row+2,opposite(side)): moves.append(row+2)
	return moves

func legal(from: int) -> Array:
	var result = []
	if from < 0 or from >= 64 or color(board[from]) != turn: return result
	for dest in pseudo(from):
		var copy = clone()
		copy.apply_unchecked(from,dest,"q")
		if not copy.in_check(turn): result.append(dest)
	return result

func clone():
	var copy = get_script().new("")
	copy.board = board.duplicate()
	copy.turn = turn
	copy.rights = rights
	copy.ep = ep
	copy.halfmove = halfmove
	copy.history = history.duplicate()
	return copy

func play(from: int, dest: int, promotion := "q") -> bool:
	if promotion not in ["q","r","b","n"] or dest not in legal(from): return false
	apply_unchecked(from,dest,promotion)
	history.append(position_key())
	return true

func apply_unchecked(from: int, dest: int, promotion: String):
	var p: String = board[from]
	var captured: String = board[dest]
	var side = color(p)
	var t = p.to_lower()
	if t == "p" and dest == ep and captured == "" and from%8 != dest%8:
		board[(from/8)*8+dest%8] = ""
		captured = "p"
	if t == "k" and abs(dest-from) == 2:
		var rook_from = (from/8)*8 + (7 if dest > from else 0)
		var rook_to = from+ (1 if dest > from else -1)
		board[rook_to] = board[rook_from]
		board[rook_from] = ""
	board[dest] = p
	board[from] = ""
	if t == "p" and dest/8 == (0 if side == "w" else 7): board[dest] = promotion.to_upper() if side == "w" else promotion
	if t == "k":
		rights = rights.replace("K" if side == "w" else "k", "").replace("Q" if side == "w" else "q", "")
	for pair in [[63,"K"],[56,"Q"],[7,"k"],[0,"q"]]:
		if from == pair[0] or dest == pair[0]: rights = rights.replace(pair[1],"")
	ep = (from+dest)/2 if t == "p" and abs(from-dest) == 16 else -1
	halfmove = 0 if t == "p" or captured != "" else halfmove+1
	turn = opposite(turn)

func all_moves() -> Array:
	var result = []
	for i in 64:
		for dest in legal(i): result.append([i,dest])
	return result

func status() -> String:
	if not has_move(): return "jaque mate" if in_check(turn) else "ahogado"
	if dead_material(): return "tablas por material insuficiente"
	if halfmove >= 150: return "tablas por 75 movimientos"
	if history.count(position_key()) >= 5: return "tablas por cinco repeticiones"
	if halfmove >= 100: return "tablas reclamables: 50 movimientos"
	if history.count(position_key()) >= 3: return "tablas reclamables: repetición"
	return "jaque" if in_check(turn) else "jugando"

func dead_material():
	var minors = 0
	var bishop_colors = {}
	for i in 64:
		match board[i].to_lower():
			"p","r","q": return false
			"n": minors += 1
			"b": bishop_colors[(i/8+i%8)%2] = true
	return minors + bishop_colors.size() <= 1

func notation(i):
	return "abcdefgh"[i%8]+str(8-i/8)

func has_move():
	for i in 64:
		if color(board[i])==turn and not legal(i).is_empty(): return true
	return false
