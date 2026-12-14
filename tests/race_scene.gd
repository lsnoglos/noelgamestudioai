extends SceneTree
const F=preload("res://editor/racing.gd")
var errors=0
func _init(): run.call_deferred()
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(F.create(),"Mundos")
	var app=home.current
	for k in app.tabs:
		app.navigate(k)
		verify(app.inspector.get_child_count()>1,k)
	for i in 4:
		app.switch_level(i)
		app.play()
		var game=app.game
		var drive=game.drive
		drive.path=""
		game.command("start")
		game._physics_process(.016)
		verify(game.mode=="play" and game.road.hero and game.index==i and drive.speed>0,"Cámara y simulación "+app.area().name)
		game.command("pause")
		var at=drive.distance
		game._physics_process(.016)
		verify(at==drive.distance,"Pausa real")
		game.command("menu")
		game.command("garage")
		drive.wallet.money=500
		game.command("buy/8")
		verify(drive.wallet.parts[8]==1 and not game.road.hero.find_children("Paint","MeshInstance3D",true,false).is_empty(),"Taller 3D")
		app.stop()
		await process_frame
	home.queue_free()
	for i in 10:
		OS.delay_msec(16)
		await process_frame
	quit(1 if errors else 0)
