extends SceneTree
const Preview = preload("res://editor/chess_preview.gd")
func _init():
	call_deferred("run")
func run():
	var p = Preview.new()
	root.add_child(p)
	p.setup()
	assert(p.tiles.size() == 64)
	for i in [1,2,3]:
		p.quality(i)
		assert(p.effect_count==4*i and p.engine.hash_mb==2**(i+1))
	p.quality(1)
	p.select_square(p.game.square("e2"))
	assert(p.game.square("e4") in p.legal_moves)
	p.ai_enabled = false
	p.select_square(p.game.square("e4"))
	assert(p.game.board[p.game.square("e4")] == "P")
	await p.animation.finished
	for move in [[11,27],[36,27]]:
		p.select_square(move[0])
		p.select_square(move[1])
		await p.animation.finished
	assert(p.game.board[27]=="P" and p.game.board[36]=="")
	p.theme_index = 2
	p.refresh()
	assert(p.tiles[27].text != "")
	p.game = preload("res://runtime/chess_rules.gd").new("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
	p.selected = p.game.square("a7")
	p.finish_player_move(p.game.square("a8"), "n")
	assert(p.game.board[p.game.square("a8")] == "N")
	await p.animation.finished
	assert(p.ended)
	p.queue_free()
	print("OK chess preview")
	quit()
