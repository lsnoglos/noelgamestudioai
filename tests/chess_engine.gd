extends SceneTree
var engine=preload("res://runtime/chess_engine.gd").new()
var level=0
var start
func _init():
	engine.connect_engine(OS.get_cmdline_user_args()[0])
	start=Time.get_ticks_msec()
	engine.search(["e2e4"],0)
func _process(_dt):
	var move=engine.poll()
	if not engine.process:
		quit(1)
	elif move:
		var g=preload("res://runtime/chess_rules.gd").new()
		if not g.play(52,36) or not g.play(g.square(move.left(2)),g.square(move.right(2))):
			engine.close()
			quit(1)
			return false
		print("Stockfish ",level," ",move," ",Time.get_ticks_msec()-start," ms")
		level+=5
		if level>10:
			engine.close()
			quit()
		else:
			start=Time.get_ticks_msec()
			engine.search(["e2e4"],level)
	return false
