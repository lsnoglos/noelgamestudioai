extends SceneTree
const M=preload("res://runtime/model.gd")
const Drive=preload("res://runtime/drive.gd")
var out
var target
var app
func _init(): run.call_deferred()

func check(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: quit(1)
	return ok

func compile_game(name):
	app.navigate("Exportar")
	var s=app.services
	s.platform=target
	s.export_game(out)
	while s.worker: await process_frame
	if not s.output:
		printerr(s.info,"\n","\n".join(s.build.log).right(3000))
		return false
	for line in s.build.log:
		if "SCRIPT ERROR" in line or "Parse Error" in line:
			printerr(line)
			return false
	print("Produced ",s.output)
	if target=="Android": return DirAccess.copy_absolute(s.output,out.path_join(name+".apk"))==OK
	return FileAccess.file_exists(s.output)

func run():
	var args=OS.get_cmdline_user_args()
	out=args[0]
	target=args[1]
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open_tableau()
	app=home.current
	var file=out.path_join("LeonLuz.nls")
	if not check(app.db.save(file),"Guardar aventura 2.5D"): return
	home.open(file)
	app=home.current
	await process_frame
	if not check(await compile_game("LeonLuz-Android"),"Exportar aventura 2.5D"): return
	quit()
