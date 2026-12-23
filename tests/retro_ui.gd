extends SceneTree

func _init(): run.call_deferred()
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	await process_frame
	for i in 3:
		var panel=home.open_retro(i)
		await process_frame
		if i==0:
			var b="4e45531a010100000000000000000000".hex_decode()
			b.resize(24592)
			var file=FileAccess.open("user://fixture.nes",FileAccess.WRITE)
			file.store_buffer(b)
			file.close()
			panel.load_rom("user://fixture.nes")
			panel.rights.button_pressed=true
			panel.offset.text="1A"
			panel.jump()
			panel.value.text="23"
			panel.apply_change()
			if panel.cart.data[26]!=35 or not panel.cart.intact():
				quit(1)
				return
			panel.undo()
			if panel.cart.data[26]!=0:
				quit(1)
				return
			await process_frame
			if DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().size():
				await RenderingServer.frame_post_draw
				var img=panel.get_texture().get_image()
				img.save_png(OS.get_cmdline_user_args()[0])
		print("PASS Galería ",i)
		panel.leave()
		await process_frame
	quit()
