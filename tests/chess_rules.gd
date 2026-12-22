extends SceneTree
const Rules = preload("res://runtime/chess_rules.gd")
var checks = 0
func check(value, label):
	checks += 1
	if not value:
		printerr("FAIL ", label)
		quit(1)
		assert(value, label)
func perft(g, depth):
	if depth == 0: return 1
	var total = 0
	for move in g.all_moves():
		var copy = g.clone()
		copy.play(move[0],move[1])
		total += perft(copy, depth-1)
	return total
func _init():
	var g = Rules.new()
	check(g.all_moves().size() == 20, "initial 20 moves")
	check(perft(g, 2) == 400, "perft depth 2")
	check(perft(g, 3) == 8902, "perft depth 3")
	check(not g.play(g.square("e2"),g.square("e5")), "illegal move rejected")
	check(g.play(g.square("e2"),g.square("e4")), "white pawn")
	check(g.play(g.square("e7"),g.square("e5")), "black pawn")
	var castle = Rules.new("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	check(castle.play(castle.square("e1"),castle.square("g1")), "castle")
	check(castle.board[castle.square("f1")] == "R", "castle rook")
	var pass_capture = Rules.new("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	check(pass_capture.play(pass_capture.square("e5"),pass_capture.square("d6")), "en passant")
	check(pass_capture.board[pass_capture.square("d5")] == "", "en passant removes pawn")
	var pinned = Rules.new("k3r3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	check(not pinned.play(pinned.square("e5"),pinned.square("d6")), "en passant exposes king")
	var ep_irrelevant = Rules.new("4k3/8/8/3p4/8/8/8/4K3 w - d6 0 1")
	var ep_none = Rules.new("4k3/8/8/3p4/8/8/8/4K3 w - - 0 1")
	check(ep_irrelevant.position_key() == ep_none.position_key(), "irrelevant en passant ignored for repetition")
	var ep_pinned = Rules.new("k3r3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	var ep_pinned_none = Rules.new("k3r3/8/8/3pP3/8/8/8/4K3 w - - 0 1")
	check(ep_pinned.position_key() == ep_pinned_none.position_key(), "illegal en passant ignored for repetition")
	var ep_valid = Rules.new("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	var ep_valid_none = Rules.new("4k3/8/8/3pP3/8/8/8/4K3 w - - 0 1")
	check(ep_valid.position_key() != ep_valid_none.position_key(), "legal en passant distinguishes positions")
	var promo = Rules.new("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
	check(promo.play(promo.square("a7"),promo.square("a8"),"n"), "underpromotion")
	check(promo.board[promo.square("a8")] == "N", "promotion knight")
	var mate = Rules.new("7k/6Q1/6K1/8/8/8/8/8 b - - 0 1")
	check(mate.status() == "jaque mate", "mate")
	var stale = Rules.new("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	check(stale.status() == "ahogado", "stalemate")
	print("OK chess rules ",checks)
	quit(0)
