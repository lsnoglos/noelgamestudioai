extends SceneTree
const Lib=preload("res://runtime/library.gd")
const M=preload("res://runtime/model.gd")
func _init(): run.call_deferred()
func run():
	var base=OS.get_cmdline_user_args()[0]
	var count=0
	for name in DirAccess.get_directories_at(base):
		var path=base.path_join(name)
		var report=M.read(path.path_join("report.json"))
		if not report: continue
		for target in ["pc","android"]:
			var bank=Lib.new()
			var n=bank.decode(path.path_join(target+".glb"))
			if not n or bank.metadata.faces!=report[target].faces:
				printerr("FAIL ",name," ",target,bank.error)
				quit(1)
				return
			root.add_child(n)
			if report[target].clips:
				var animator=Lib.animator(n)
				if not animator or not animator.get_animation_list().size():
					printerr("FAIL clips ",name)
					quit(1)
					return
				var clip=animator.get_animation_list()[0]
				if report[target].skins: clip="Walking_A"
				if not animator.has_animation(clip):
					printerr("FAIL ",clip)
					quit(1)
					return
				animator.play(clip)
				animator.advance(.26)
			n.free()
			count+=1
		print("PASS ",name," ",report.pc.faces," / ",report.android.faces)
	quit(0 if count==20 else 1)
