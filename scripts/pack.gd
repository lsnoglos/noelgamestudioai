extends SceneTree
# Keep GDScript sources for runtime-only builds. This pack has no import cache or developer tools.
var pack=PCKPacker.new()
var failed=false
func add(path):
	if pack.add_file(path,ProjectSettings.globalize_path(path))!=OK:
		printerr(path)
		failed=true
func _init():
	var out=OS.get_cmdline_user_args()[0]
	if pack.pck_start(out)!=OK:
		quit(1)
		return
	add("res://project.godot")
	if pack.add_file("res://.godot/global_script_class_cache.cfg",ProjectSettings.globalize_path("res://scripts/empty_classes.cfg"))!=OK: failed=true
	for folder in ["assets","editor","runtime","ai","providers","examples","exporters","third_party"]:
		var path="res://"+folder
		for file in DirAccess.get_files_at(path):
			if file.get_extension() in ["webp","png","svg","gd","tscn","txt","glb","noel","json"]: add(path+"/"+file)
	quit(0 if pack.flush()==OK and not failed else 1)
