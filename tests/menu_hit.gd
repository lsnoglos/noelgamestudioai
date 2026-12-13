extends SceneTree
# Locate the rendered accent button in an unmodified demo using the actual screen resolution.
func _init():
	var args=OS.get_cmdline_user_args()
	var img=Image.load_from_file(args[0])
	if not img:
		quit(1)
		return
	var best=0
	var center=Vector2i.ZERO
	var w=img.get_width()
	var h=img.get_height()
	var rows=[]
	for y in range(int(h*.4),int(h*.89),2):
		var run=0
		for x in range(0,w,3):
			var c=img.get_pixel(x,y)
			if c.r>.27 and c.r<.54 and c.g>.73 and c.b>.54 and c.b<.88 and c.g>c.b:
				run+=3
				if run>best:
					best=run
					center=Vector2i(x-run/2,y)
			else: run=0
		if best>w*.13:
			if rows.is_empty() or y<=rows.back()+2: rows.append(y)
			if rows.size()>=5: break
	print("Pantalla ",w,"x",h," · botón ",center," · ancho ",best)
	if best<w*.13:
		img.resize(240,135,Image.INTERPOLATE_BILINEAR)
		print("FRAME ",Marshalls.raw_to_base64(img.save_jpg_to_buffer(.72)))
		quit(1)
		return
	var file=FileAccess.open(args[1],FileAccess.WRITE)
	file.store_string("%d %d\n"%[center.x,center.y+maxi(4,int(h*.019))])
	file.close()
	quit()
