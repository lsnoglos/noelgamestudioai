extends SceneTree
## Check the staged export contract without compiling another set of games.
const Factory=preload("res://editor/racing.gd")
const Policy=preload("res://runtime/lan_config.gd")
const Build=preload("res://exporters/build.gd")
var errors=0

func test(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1

func _init():
	var doc=Factory.create()
	test(Policy.enabled(doc) and doc.lan.players==4,"Plantilla LAN")
	var legacy=doc.duplicate(true)
	legacy.erase("lan")
	test(not Policy.enabled(legacy) and Factory.M.check(legacy,true)=="","NLS anterior sigue individual")
	var old=doc.lan.duplicate(true)
	test(not Policy.configure(doc,{"tool":"lan.configure","mode":"LAN","players":4.5,"discovery":true}) and doc.lan==old,"Rechazar capacidad LAN inválida sin modificar documento")
	for platform in ["Windows","Android","Web"]:
		var b=Build.new()
		var ok=b.stage(doc,"",platform,"org.noel.racing")
		test(ok,"Preparar exportación "+platform+" · "+b.error)
		if not ok: continue
		var game=JSON.parse_string(FileAccess.get_file_as_string(b.work.path_join("game.noel")))
		# JSON reads numbers as floats; compare the same serialized policy on both sides.
		var expected=JSON.parse_string(JSON.stringify(doc.lan))
		var actual=game.get("lan") if game is Dictionary else null
		var matches=game is Dictionary and (not game.has("lan") if platform=="Web" else Policy.valid(actual) and actual==expected)
		test(matches,"Política de red "+platform+" · "+str(actual))
		if platform=="Android":
			var cfg=ConfigFile.new()
			var loaded=cfg.load(b.work.path_join("export_presets.cfg"))==OK
			test(loaded and cfg.get_value("preset.0.options","permissions/internet",false) and cfg.get_value("preset.0.options","permissions/access_network_state",false),"Permisos Android de red local")
	quit(1 if errors else 0)
