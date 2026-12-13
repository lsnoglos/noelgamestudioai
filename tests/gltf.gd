extends SceneTree
func _init():
	var source=FileAccess.get_file_as_bytes("res://assets/rogue_hooded.glb")
	var n=source.decode_u32(12)
	var doc=JSON.parse_string(source.slice(20,20+n).get_string_from_utf8())
	var folder=ProjectSettings.globalize_path("user://qa/"+preload("res://runtime/model.gd").uid())
	DirAccess.make_dir_recursive_absolute(folder)
	var bin=FileAccess.open(folder+"/hero.bin",FileAccess.WRITE)
	bin.store_buffer(source.slice(n+28,n+28+int(doc.buffers[0].byteLength)))
	bin.close()
	var path=folder+"/hero.gltf"
	var converter=preload("res://editor/gltf_import.gd").new()
	var bank=preload("res://runtime/library.gd").new()
	for uri in ["hero.bin","../hero.bin","https://invalid.example/other.bin"]:
		doc.buffers[0].uri=uri
		var file=FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify(doc))
		file.close()
		var output=converter.convert(path)
		print(uri," · ",output," ",converter.error)
		if uri=="hero.bin":
			var node=bank.decode(output) if output else null
			if not node or bank.metadata.animations.size()!=76 or bank.metadata.textures!=1:
				quit(1)
				return
			node.free()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(output))
		elif output:
			quit(1)
			return
	quit()
