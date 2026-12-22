extends SceneTree
func _init(): run.call_deferred()
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open_chess()
	await process_frame
	var app=home.current
	var db=app.db
	var path="user://tests/AjedrezLR.nls"
	if not db.save(path):
		printerr("FAIL save ",db.error)
		quit(1)
		return
	var copy=preload("res://editor/storage.gd").new()
	if not copy.open(ProjectSettings.globalize_path(path)) or copy.data.chess.level!=5:
		printerr("FAIL open ",copy.error)
		quit(1)
		return
	var build=preload("res://exporters/build.gd").new()
	for target in ["Windows","Android","Linux","Web"]:
		if not build.stage(copy.data,copy.root,target):
			printerr("FAIL stage ",build.error)
			quit(1)
			return
		print("PASS ",target," ",build.work)
	app.play()
	await process_frame
	var board=app.game
	board.select_square(52)
	board.select_square(36)
	for i in 240:
		await process_frame
		if board.moves.size()==2 and not board.busy: break
	if board.moves.size()!=2 or board.game.turn!="w":
		printerr("FAIL response")
		quit(1)
		return
	print("PASS NLS y partida ",board.moves)
	app.stop()
	await process_frame
	quit()
