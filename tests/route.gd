extends SceneTree
var game
var failed=false
func _init(): run.call_deferred()
func key(k,p):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=p
	game._input(e)
func walk_to(point:Vector2,expected_area=0):
	for tick in 600:
		if game.mode!="play" or game.index!=expected_area: break
		var p=game.hero.position
		if Vector2(p.x,p.z).distance_to(point)<.26: break
		key(KEY_W,p.z>point.y+.14)
		key(KEY_S,p.z<point.y-.14)
		key(KEY_A,p.x>point.x+.14)
		key(KEY_D,p.x<point.x-.14)
		await physics_frame
		if tick==599: failed=true
	for k in [KEY_W,KEY_S,KEY_A,KEY_D]: key(k,false)
	print(point," => ",game.hero.position," · ",game.mode," · área ",game.index," · sellos ",game.collected.size()," · salud ",game.health," · puntuación ",game.score)
func run():
	var project=preload("res://runtime/model.gd").read("res://examples/Bosque.noel")
	game=preload("res://runtime/game.gd").new()
	root.add_child(game)
	game.setup(project,"")
	game.command("start")
	for i in 4: await physics_frame
	key(KEY_F,true)
	key(KEY_SHIFT,true)
	for point in [Vector2(0,11),Vector2(0,0),Vector2(0,-8),Vector2(-7,-8),Vector2(-7,-13),Vector2(-7,-8),Vector2(0,-8),Vector2(0,-20)]:
		await walk_to(point)
		if failed: break
	if game.index==1:
		await walk_to(Vector2(0,-20),1)
	if game.mode!="win": failed=true
	game.queue_free()
	for i in 10:
		OS.delay_msec(15)
		await physics_frame
	quit(1 if failed else 0)
