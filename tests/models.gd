extends SceneTree
const S=preload("res://editor/model_studio.gd")
const F=preload("res://editor/racing.gd")
var failures=0
func _init(): run.call_deferred()
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func run():
	var bank=preload("res://runtime/library.gd").new()
	for entry in F.M.read("res://assets/avenue.json").values():
		var path=bank.resolve(entry,"")
		var node=bank.decode(path)
		verify(node and bank.metadata.materials>=2 and bank.metadata.faces>=36 and FileAccess.get_sha256(path)==entry.sha256 and S.valid(entry.recipe),entry.label)
		if node: node.free()
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(F.create(),"Modelos 3D")
	var app=home.current
	var s=app.services
	var bad=S.DEFAULT.duplicate()
	bad.script="/tmp/foreign"
	verify(not S.valid(bad) and not S.valid({"kind":"eval"}),"Sin código en las recetas")
	s.revision=app.db.revision
	s.level=app.idx
	s.prompt="Genera con Blender una casa"
	s.review(S.compact().decode.call(S.DEFAULT))
	verify(s.proposal.size()>0 and s.pid<0,"Revisión obligatoria")
	if "--generate" in OS.get_cmdline_user_args():
		var count=app.db.data.assets.size()
		s.accept()
		var limit=Time.get_ticks_msec()+45000
		while s.pid>0 and Time.get_ticks_msec()<limit:
			OS.delay_msec(25)
			await process_frame
		verify(app.db.data.assets.size()==count+1,s.info)
		var path=ProjectSettings.globalize_path("user://qa/"+app.db.data.id+".nls")
		var key=app.panel.asset_key
		verify(app.db.save(path) and app.db.open(path) and app.db.data.assets.get(key,{}).get("recipe",{}).get("kind")=="Casa","GLB y parámetros en NLS")
	home.queue_free()
	for i in 6: await process_frame
	quit(1 if failures else 0)
