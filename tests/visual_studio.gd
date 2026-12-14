extends SceneTree
func _init(): run.call_deferred()
var path
func capture(name):
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(path.path_join(name+".jpg"),.94)
func run():
	path=OS.get_cmdline_user_args()[0]
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.items=[]
	home.refresh()
	await capture("inicio")
	var w=home.wizard("3D")
	await capture("guia")
	w.hide()
	w.queue_free()
	home.start(preload("res://editor/racing.gd").create(),"Gráficos")
	for page in ["Gráficos","Cápsulas","Modelos 3D"]:
		home.current.navigate(page)
		await capture({"Gráficos":"studio","Cápsulas":"capsulas","Modelos 3D":"modelos"}[page])
	home.queue_free()
	for i in 6: await process_frame
	if not FileAccess.file_exists(path.path_join("q3.nls")):
		quit()
		return
	var db=preload("res://editor/storage.gd").new()
	db.open(path.path_join("q3.nls"))
	root.content_scale_size=Vector2i(630,1120)
	root.size=root.content_scale_size
	var r=preload("res://runtime/race.gd").new()
	root.add_child(r)
	r.setup(db.data,db.root)
	r.drive.path=""
	r.command("track/1")
	r.set_physics_process(false)
	r.drive.distance=120
	r.drive.speed=28
	r.ttl=0
	r.drive.add_actor("car",-3.9,25,12,true)
	r.drive.add_actor("car",3.9,54,15)
	r.road.frame(0,"play")
	r.hud.queue_redraw()
	await capture("qwen")
	r.queue_free()
	for i in 10: await process_frame
	quit()
