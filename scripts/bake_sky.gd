extends SceneTree
## Store the RGB9_E5 words losslessly in an RGBA8 carrier. No runtime EXR codec.
func _init():
	for name in ["sky","dusk"]:
		var img=Image.new()
		var src=OS.get_cmdline_user_args()[0].path_join(name+".hdr")
		if img.load(src)!=OK:
			quit(1)
			return
		img.convert(Image.FORMAT_RGBF)
		img.resize(512,256,Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGBE9995)
		var raw=Image.create_from_data(512,256,false,Image.FORMAT_RGBA8,img.get_data())
		var target="res://assets/"+name+"_hdr.png"
		raw.save_png(target)
		print(name," ",FileAccess.get_sha256(src)," ",FileAccess.get_sha256(target))
	quit()
