extends RefCounted
## Parse embedded GLB payloads only. Never load scripts or foreign .tscn/.tres resources.
const Model=preload("res://runtime/model.gd")
var cache={}
var metadata={}
var error=""

static func resolve(entry:Dictionary,root:String) -> String:
	if not Model.safe_file(entry.file): return ""
	var path=root.path_join("resources/"+entry.file) if entry.get("local",false) else "res://assets/"+entry.file
	return path+".bytes" if FileAccess.file_exists(path+".bytes") else path

func decode(path:String) -> Node3D:
	error="GLB inválido o con referencias externas"
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<24 or f.get_length()>134217728: return null
	var bytes=f.get_buffer(f.get_length())
	f.close()
	if bytes.slice(0,4).get_string_from_ascii()!="glTF" or bytes.decode_u32(4)!=2 or bytes.decode_u32(8)!=bytes.size(): return null
	var length=bytes.decode_u32(12)
	if length>bytes.size()-20 or length>33554432: return null
	var header=JSON.parse_string(bytes.slice(20,20+length).get_string_from_utf8())
	if not header is Dictionary or not header.has("meshes"): return null
	for category in ["images","buffers"]:
		if not header.get(category,[]) is Array: return null
		for item in header.get(category,[]):
			if not item is Dictionary or item.has("uri"): return null
	var doc=GLTFDocument.new()
	var state=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK: return null
	var node=doc.generate_scene(state)
	if not node or not node is Node3D: return null
	var polys=0
	var bounds=AABB()
	var skinned=false
	for part in node.find_children("*","MeshInstance3D",true,false):
		if not part.mesh: continue
		skinned=skinned or part.skin!=null
		var b=part.get_aabb()
		bounds=b if not bounds.has_volume() else bounds.merge(b)
		for i in part.mesh.get_surface_count():
			var raw=part.mesh.surface_get_arrays(i)
			if raw[Mesh.ARRAY_COLOR]!=null and header.get("asset") is Dictionary and header.asset.get("generator","")=="Noel Road Kit 1":
				var surface=part.mesh.surface_get_material(i)
				if surface is StandardMaterial3D:
					surface.vertex_color_use_as_albedo=true
					surface.vertex_color_is_srgb=true
			elif raw[Mesh.ARRAY_COLOR]!=null and header.get("materials",[]).is_empty():
				var mat=StandardMaterial3D.new()
				mat.vertex_color_use_as_albedo=true
				mat.vertex_color_is_srgb=true
				mat.roughness=.86
				part.mesh.surface_set_material(i,mat)
			var idx=raw[Mesh.ARRAY_INDEX]
			polys+=int((idx.size() if idx!=null else raw[Mesh.ARRAY_VERTEX].size())/3.0)
	if not polys:
		node.free()
		return null
	var player=animator(node)
	metadata={"faces":polys,"dimensions":[bounds.size.x,bounds.size.y,bounds.size.z],"skin":skinned,"bones":header.get("skins",[]).size()>0,"animations":Array(player.get_animation_list()) if player else [],"materials":header.get("materials",[]).size(),"textures":header.get("textures",[]).size(),"bytes":bytes.size()}
	error=""
	return node

static func animator(node:Node) -> AnimationPlayer:
	var parts=node.find_children("*","AnimationPlayer",true,false)
	return null if parts.is_empty() else parts[0]

func fetch(entry:Dictionary,root:String):
	var path=resolve(entry,root)
	if not cache.has(path):
		var prototype=decode(path)
		if not prototype: return null
		var scene=PackedScene.new()
		if scene.pack(prototype)!=OK:
			prototype.free()
			return null
		prototype.free()
		cache[path]=scene
	return cache[path].instantiate()

static func animate(actor:Node,obj:Dictionary,state:String,loop=true):
	var anim=animator(actor)
	if anim==null: return
	var key=obj.get("animations",{}).get(state,"")
	if not anim.has_animation(key): return
	if anim.current_animation==key and anim.is_playing(): return
	anim.get_animation(key).loop_mode=Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	anim.play(key,.12)
	anim.advance(0)

## Preserve each original surface, texture, shader and alpha. Override this instance only.
static func tint(node:Node3D,color:Color):
	for mi in node.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh: continue
		for i in mi.mesh.get_surface_count():
			var original=mi.mesh.surface_get_material(i)
			if original and not original is BaseMaterial3D: continue
			var mat=original.duplicate() if original else StandardMaterial3D.new()
			mat.albedo_color=mat.albedo_color*color
			mi.set_surface_override_material(i,mat)

var textures={}
func png(entry,root):
	var path=resolve(entry,root)
	if path in textures: return textures[path]
	var bytes=FileAccess.get_file_as_bytes(path)
	var image=Image.new()
	if bytes.size()<24 or bytes.size()>33554432 or bytes.slice(16,20).hex_encode().hex_to_int()>4096 or bytes.slice(20,24).hex_encode().hex_to_int()>4096 or image.load_png_from_buffer(bytes)!=OK: return null
	image.generate_mipmaps()
	textures[path]=ImageTexture.create_from_image(image)
	return textures[path]

func appearance(node,o,g,folder):
	if o.tint: tint(node,Color(o.tint))
	var params=o.get("pbr",{})
	if not params: return
	for mi in node.find_children("*","MeshInstance3D",true,false):
		if not mi.mesh: continue
		for i in mi.mesh.get_surface_count():
			var source=mi.get_active_material(i)
			if source and not source is StandardMaterial3D: continue
			var mat=source.duplicate() if source else StandardMaterial3D.new()
			for key in ["metallic","roughness"]:
				if params.has(key): mat.set(key,params[key])
			for key in preload("res://runtime/quality.gd").MAPS:
				if not params.has(key): continue
				var tex=png(g.maps[params[key]],folder)
				if not tex: continue
				mat.set(key.trim_suffix("_map")+"_texture",tex)
				if key=="normal_map": mat.normal_enabled=true
				if key=="ao_map": mat.ao_enabled=true
				if key=="metallic_map" and not params.has("metallic"): mat.metallic=1.0
			if params.has("relief"): mat.normal_scale=params.relief
			if params.has("occlusion"): mat.ao_light_affect=params.occlusion
			mi.set_surface_override_material(i,mat)
