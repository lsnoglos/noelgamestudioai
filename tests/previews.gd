extends SceneTree
func _init(): run.call_deferred()
func run():
	for item in [["editor2","2D",Rect2i(182,97,824,490)],["editor3","3D",Rect2i(182,97,824,509)]]:
		var image=Image.load_from_file(OS.get_cmdline_user_args()[0].path_join(item[0]+".png"))
		var img=image.get_region(item[2])
		img.resize(480,roundi(img.get_height()*480.0/img.get_width()),Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/preview"+item[1]+".png")
	quit()
