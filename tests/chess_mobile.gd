extends SceneTree
const Board=preload("res://runtime/chess.gd")
func _init(): run.call_deferred()
func run():
	var a=Board.new()
	var b=Board.new()
	for board in [a,b]:
		root.add_child(board)
		board.setup()
	a.wood=preload("res://runtime/chess_wood.gd").new()
	a.add_child(a.wood)
	a.wood.setup()
	a.connect_lan("")
	b.connect_lan("127.0.0.1")
	for i in 100:
		await process_frame
		if a.connected and b.connected: break
	assert(a.connected and b.connected)
	assert(b.grid.get_child(0)==b.tiles[63] and a.grid.get_child(0)==a.tiles[0])
	b.wood=preload("res://runtime/chess_wood.gd").new()
	b.add_child(b.wood)
	b.wood.setup()
	b.refresh()
	await process_frame
	for board in [a,b]:
		var model=board.wood
		for j in 64:
			var index=j if board==a else 63-j
			var uv=model.camera.unproject_position(model.point(index))/Vector2(model.view.size)
			assert((uv*Vector2(8,9)-Vector2(j%8+.5,j/8+1.5)).length()<.01)
	b.wood.hide()
	b.refresh()
	for move in [[52,36],[11,27],[36,27]]:
		var side=a if a.game.turn=="w" else b
		var start=Time.get_ticks_usec()
		side.select_square(move[0])
		print("Selection us ",Time.get_ticks_usec()-start)
		side.select_square(move[1])
		for i in 240:
			await process_frame
			if not a.busy and not b.busy and a.moves==b.moves: break
		assert(a.moves==b.moves and a.game.board==b.game.board)
	assert(is_equal_approx(a.wood.camera.size,9.0))
	assert(a.moves.size()==3 and a.captured[0]!="" and a.wood.pieces.size()==31)
	a.SAVE="user://test-"+str(Time.get_ticks_usec())+".json"
	a.save_game()
	var restored=Board.new()
	root.add_child(restored)
	restored.setup()
	restored.SAVE=a.SAVE
	restored.restore_game()
	assert(restored.game.board==a.game.board and restored.captured==a.captured and restored.game.turn=="b")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(a.SAVE))
	print("PASS LAN 3D 2D capture")
	quit()
