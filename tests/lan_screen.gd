extends SceneTree
## Render the host while a second ENet peer joins. No mock lobby or overlay.
const Factory=preload("res://editor/racing.gd")
const LAN=preload("res://runtime/lan.gd")
var game
var guest
func _init(): run.call_deferred()

func shot(label):
	game.hud.queue_redraw()
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	var file=OS.get_cmdline_user_args()[0].path_join(label+".jpg")
	root.get_texture().get_image().save_jpg(file,.91)
	print("captured ",label)

func run():
	root.content_scale_size=Vector2i(540,960)
	root.size=root.content_scale_size
	var d=Factory.create()
	game=preload("res://runtime/race.gd").new()
	root.add_child(game)
	game.setup(d,"")
	game.drive.path=""
	game.set_physics_process(false)
	game.command("lan/open")
	var n=game.net
	n.screen.nick.text="Noel"
	await shot("red")
	game.command("lan/host")
	guest=LAN.new()
	root.add_child(guest)
	guest.setup(d.lan,n.room.code,4,["jump","boost"])
	guest.connect_to("Elena","127.0.0.1")
	while guest.phase!="lobby": await process_frame
	guest.send("ready",true)
	game.command("lan/ready")
	while not n.room.can_start(): await process_frame
	await shot("sala")
	game.command("lan/start")
	while guest.phase!="race": await process_frame
	var remote=n.field.drivers[guest.me].drive
	for i in 410:
		n.field.input_frame(guest.me,i,0,1)
		game._physics_process(1.0/60)
	guest.send("boost")
	while remote.service.boost_count==3: await process_frame
	for i in 75:
		n.field.input_frame(guest.me,i+410,0,1)
		game._physics_process(1.0/60)
	await shot("carrera")
	game.command("pause")
	await shot("tabla")
	guest.queue_free()
	game.queue_free()
	for i in 6: await process_frame
	quit()
