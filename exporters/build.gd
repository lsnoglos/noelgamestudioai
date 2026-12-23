extends RefCounted
## Runtime-only staging area. Never recursively copy the editor or a project directory.
const Model=preload("res://runtime/model.gd")
const Library=preload("res://runtime/library.gd")
const RUNTIME=["tableau.gd","playhouse.gd","lantern_session.gd","chess_face.gd","chess_wood.gd","chess.gd","chess_engine.gd","chess_rules.gd","combat_room.gd","combat_field.gd","combat_lan.gd","combat_state.gd","combat_fx.gd","combat_hud.gd","race_lan.gd","lan_ui.gd","race_field.gd","race_wire.gd","lan.gd","lan_config.gd","civil.gd","diner.gd","journey.gd","showroom.gd","surfaces.gd","quality.gd","look.gd","capsules.gd","widgets.gd","progression.gd","race.gd","race_ui.gd","road.gd","drive.gd","game2.gd","sprites.gd","session2.gd","validate2.gd","validate.gd","mark.svg","main.tscn","main.gd","model.gd","game.gd","controls.gd","audio.gd","hud.gd","library.gd","world.gd","terrain.gd"]
const PLATFORMS={"Windows":["Windows Desktop","exe"],"Android":["Android","apk"],"Linux":["Linux","x86_64"],"Web":["Web","html"]}
const PACK_FIELDS=["format","name","genre","goal","levels","difficulties","keys","touch","menu","graphics","rules","volume","tempo"]
var error=""
var log=[]
var result=""
var work=""
var engine=""
var java=""
var sdk=""
var templates=""
var process=-1
var cancelled=false

func _init():
	var dev=OS.has_feature("editor")
	var base=OS.get_executable_path().get_base_dir()
	engine=OS.get_executable_path() if dev else base.path_join("tools/Godot.exe")
	java=OS.get_environment("JAVA_HOME")
	sdk=OS.get_environment("ANDROID_HOME")
	if not dev:
		templates=base.path_join("tools/templates")
		if DirAccess.dir_exists_absolute(base.path_join("tools/java")): java=base.path_join("tools/java")
		if DirAccess.dir_exists_absolute(base.path_join("tools/android")): sdk=base.path_join("tools/android")

func fail(reason):
	error=reason
	log.append(reason)
	return false

func write(path:String,txt:String):
	var f=FileAccess.open(work.path_join(path),FileAccess.WRITE)
	if not f: return fail("Error de escritura · "+path)
	f.store_string(txt)
	f.close()
	return true

func copy(src:String,dest:String):
	var f=FileAccess.open(src,FileAccess.READ)
	if not f: return fail("Falta "+src.get_file())
	var out=FileAccess.open(work.path_join(dest),FileAccess.WRITE)
	if not out: return fail("No se pudo guardar "+dest)
	while f.get_position()<f.get_length():
		var block=f.get_buffer(mini(1048576,f.get_length()-f.get_position()))
		if block.is_empty(): return fail("Error de lectura")
		out.store_buffer(block)
		if out.get_error()!=OK: return fail("Disco lleno")
	out.close()
	f.close()
	return true

func stage(d,folder,target,package="org.noel.bosque",version="1.0"):
	error=Model.check(d,true)
	if error: return false
	if not PLATFORMS.has(target): return fail("Destino inválido")
	var re=RegEx.new()
	re.compile("^[a-z][a-z0-9_]*(\\.[a-z][a-z0-9_]*)+$")
	if not re.search(package) or not version.is_valid_filename(): return fail("Paquete o versión inválidos")
	work=ProjectSettings.globalize_path("user://build/"+Model.uid())
	for dir in ["runtime","assets","resources","licenses"]:
		if DirAccess.make_dir_recursive_absolute(work.path_join(dir))!=OK: return fail("No se pudo preparar el directorio temporal")
	for script in RUNTIME:
		if not copy("res://runtime/"+script,"runtime/"+script): return false
	for file in ["godot-license.txt","godot-copyright.txt"]:
		if not copy("res://third_party/"+file,"licenses/"+file): return false
	var game={}
	for key in PACK_FIELDS: game[key]=d[key]
	if d.has("sequence"): game.sequence=d.sequence
	game.menu=d.menu.duplicate(true)
	game.graphics=d.graphics.duplicate(true)
	game.mode=d.get("mode","3D")
	if game.mode=="2D":
		if d.has("tableau"):
			game.tableau=d.tableau
			game.id=d.id
			if d.has("closing"): game.closing=d.closing
			game.author=d.get("author","")
			for key in preload("res://runtime/tableau.gd").ART:
				var file="assets/"+key+".webp"
				if not copy("res://"+file,file+".bytes"): return false
		if d.has("chess"): game.chess=d.chess
		game.sounds=d.sounds
		game.progression=d.progression
	game.assets={}
	game.audio={}
	if d.has("racing"):
		game.racing=d.racing
		for k in d.racing.traffic+[d.racing.dog,d.racing.obstacle]:
			game.assets[k]=d.assets[k].duplicate(true)
	if target in ["Windows","Android","Linux"] and d.has("lan"): game.lan=d.lan
	var credits=["Godot Engine · MIT · godotengine.org/license"]
	for a in d.levels:
		if d.has("tableau"):
			for o in a.set.cast:
				for part in o.parts:
					if part is String: game.assets[part]=d.assets[part].duplicate(true)
		for obj in a.objects:
			if not game.assets.has(obj.asset): game.assets[obj.asset]=d.assets[obj.asset].duplicate(true)
	for k in d.audio: game.audio[k]=d.audio[k].duplicate(true)
	if game.mode=="3D":
		for key in ["sky_hdr.png","dusk_hdr.png"]:
			if not copy("res://assets/"+key,"assets/"+key+".bytes"): return false
		credits.append("Kloofendal 48d Partly Cloudy / Industrial Sunset 02 · Greg Zaal, Sergej Majboroda, Jarod Guest · Poly Haven CC0")
	for entry in game.assets.values()+game.audio.values()+game.menu.get("pictures",{}).values()+game.graphics.get("maps",{}).values():
		if not entry.get("license","") or entry.license=="Sin confirmar": return fail("Revisar licencia · "+entry.file)
		var src=Library.resolve(entry,folder)
		var rel=("resources/" if entry.get("local",false) else "assets/")+entry.file
		if not copy(src,rel+".bytes"): return false
		if entry.get("sha256","") and FileAccess.get_sha256(work.path_join(rel+".bytes"))!=entry.sha256: return fail("Integridad incorrecta · "+entry.file)
		credits.append(entry.file+" · "+entry.get("author","")+" · "+entry.license)
		for key in ["url","source","sha256","tags","original","date","animations"]: entry.erase(key)
	if not write("licenses/credits.txt","\n".join(credits)) or not write("game.noel",JSON.stringify(game,"",false,true)): return false
	var cfg=ConfigFile.new()
	cfg.set_value("","config_version",5)
	cfg.set_value("application","config/name",d.name)
	cfg.set_value("application","config/icon","res://runtime/mark.svg")
	cfg.set_value("application","config/version",version)
	cfg.set_value("application","run/main_scene","res://runtime/main.tscn")
	var renderer=preload("res://runtime/quality.gd").renderer(d,target)
	cfg.set_value("application","config/features",PackedStringArray(["4.7",{"forward_plus":"Forward Plus","mobile":"Mobile","gl_compatibility":"GL Compatibility"}[renderer]]))
	cfg.set_value("rendering","renderer/rendering_method",renderer)
	cfg.set_value("rendering","rendering_device/fallback_to_opengl3",true)
	cfg.set_value("rendering","renderer/rendering_method.mobile",renderer if target=="Android" else "gl_compatibility")
	cfg.set_value("rendering","textures/vram_compression/import_etc2_astc",true)
	cfg.set_value("display","window/size/viewport_width",int(d.graphics.width))
	cfg.set_value("display","window/size/viewport_height",int(d.graphics.height))
	cfg.set_value("display","window/stretch/mode","canvas_items")
	cfg.set_value("display","window/stretch/aspect","expand")
	cfg.set_value("display","window/handheld/orientation",1 if d.graphics.height>d.graphics.width else 0)
	if d.has("racing") or d.touch.get("tilt",false): cfg.set_value("input_devices","sensors/enable_accelerometer",true)
	cfg.set_value("application","run/max_fps",int(d.graphics.fps))
	if cfg.save(work.path_join("project.godot"))!=OK: return fail("Error al configurar el motor")
	var presets=ConfigFile.new()
	var opts={"name":"Game","platform":PLATFORMS[target][0],"runnable":true,"export_filter":"all_resources","include_filter":"*.noel,*.bytes,*.txt","exclude_filter":"","export_path":"","script_export_mode":2}
	for key in opts: presets.set_value("preset.0",key,opts[key])
	var opt="preset.0.options"
	if target=="Android":
		presets.set_value(opt,"package/unique_name",package)
		presets.set_value(opt,"package/signed",false)
		if d.has("racing"): presets.set_value(opt,"permissions/vibrate",true)
		if d.has("chess") or preload("res://runtime/lan_config.gd").enabled(d):
			presets.set_value(opt,"permissions/internet",true)
			presets.set_value(opt,"permissions/access_network_state",true)
		presets.set_value(opt,"architectures/arm64-v8a",true)
		presets.set_value(opt,"architectures/armeabi-v7a",false)
		presets.set_value(opt,"architectures/x86_64",true)
		presets.set_value(opt,"version/name",version)
	if target=="Web": presets.set_value(opt,"variant/thread_support",false)
	if target in ["Windows","Linux"]:
		presets.set_value(opt,"binary_format/embed_pck",true)
		presets.set_value(opt,"application/modify_resources",false)
		presets.set_value(opt,"debug/export_console_wrapper",0)
	if templates:
		var filenames={"Windows":"windows_release_x86_64.exe","Android":"android_debug.apk","Web":"web_nothreads_release.zip","Linux":"linux_release.x86_64"}
		var file=templates.path_join(filenames[target])
		if not FileAccess.file_exists(file): return fail("Falta plantilla "+file.get_file())
		presets.set_value(opt,"custom_template/debug" if target=="Android" else "custom_template/release",file)
	if target=="Android" and d.has("chess"):
		var chess_template=templates.path_join("android_chess.apk") if templates else OS.get_environment("NOEL_CHESS_TEMPLATE")
		if chess_template:
			presets.set_value(opt,"custom_template/debug",ProjectSettings.globalize_path(chess_template))
		cfg.set_value("display","window/handheld/orientation",1)
		cfg.set_value("display","window/size/viewport_width",480)
		cfg.set_value("display","window/size/viewport_height",800)
		if cfg.save(work.path_join("project.godot"))!=OK: return fail("Error de pantalla")
	if presets.save(work.path_join("export_presets.cfg"))!=OK: return fail("Error en perfil de exportación")
	return true

func execute(program,args):
	if cancelled: return false
	var pipes=OS.execute_with_pipe(program,args,false)
	if pipes.is_empty(): return fail("No se inició "+program.get_file())
	process=pipes.pid
	while true:
		for pipe in [pipes.stdio,pipes.stderr]:
			var line=pipe.get_buffer(65536).get_string_from_utf8()
			if line: log.append(line)
		if not OS.is_process_running(process): break
		OS.delay_msec(40)
	var code=OS.get_process_exit_code(process)
	process=-1
	if cancelled: return fail("Operación cancelada")
	if code!=0: return fail("Falló "+program.get_file()+" · salida "+str(code))
	return true

func cancel():
	cancelled=true
	if process>0 and OS.is_process_running(process): OS.kill(process)

func android_setup():
	var ext=".exe" if OS.get_name()=="Windows" else ""
	if not FileAccess.file_exists(java.path_join("bin/keytool"+ext)) or not FileAccess.file_exists(sdk.path_join("platform-tools/adb"+ext)) or not FileAccess.file_exists(sdk.path_join("build-tools/36.0.0/lib/apksigner.jar")):
		return fail("Instala Java, Platform Tools y Build Tools 36 en Configuración")
	var folder=engine.get_base_dir()
	# Never write into a developer's personal Godot configuration.
	if FileAccess.file_exists(folder.path_join("_sc_")) and folder.get_file()=="tools":
		var dir=folder.path_join("editor_data")
		if DirAccess.make_dir_recursive_absolute(dir)!=OK: return fail("La carpeta de herramientas no es escribible")
		var path=dir.path_join("editor_settings-4.7.tres")
		var text="[gd_resource type=\"EditorSettings\" format=3]\n\n[resource]\n"
		if FileAccess.file_exists(path): text=FileAccess.get_file_as_string(path)
		var fields={"export/android/java_sdk_path":java.simplify_path(),"export/android/android_sdk_path":sdk.simplify_path()}
		var lines=text.split("\n")
		for k in fields:
			var value=k+" = "+JSON.stringify(fields[k])
			var found=false
			for i in lines.size():
				if lines[i].begins_with(k+" ="):
					lines[i]=value
					found=true
			if not found: lines.append(value)
		var settings=FileAccess.open(path,FileAccess.WRITE)
		if not settings: return fail("No se puede configurar el SDK privado")
		settings.store_string("\n".join(lines))
		settings.close()
	return true

func sign_apk(apk):
	var ext=".exe" if OS.get_name()=="Windows" else ""
	var keytool=java.path_join("bin/keytool"+ext)
	var signer=sdk.path_join("build-tools/36.0.0/lib/apksigner.jar")
	var key=ProjectSettings.globalize_path("user://debug.keystore")
	if not FileAccess.file_exists(signer) or not FileAccess.file_exists(keytool):
		return fail("Falta JDK o Android Build Tools 36.0.0")
	# Android standard debug identity, never used for release.
	if not FileAccess.file_exists(key):
		if not execute(keytool,["-genkeypair","-keystore",key,"-storepass","android","-keypass","android","-alias","androiddebugkey","-dname","CN=Android Debug,O=Android,C=US","-keyalg","RSA","-validity","10000"]): return false
	var jvm=java.path_join("bin/java"+ext)
	if not execute(jvm,["-jar",signer,"sign","--ks",key,"--ks-pass","pass:android","--ks-key-alias","androiddebugkey",apk]): return false
	return execute(jvm,["-jar",signer,"verify","--verbose",apk])

func build(d,folder,target,output,package="org.noel.bosque",version="1.0"):
	log.append("Validando y copiando los recursos usados")
	if not stage(d,folder,target,package,version): return false
	if target=="Android" and not android_setup(): return false
	if not FileAccess.file_exists(engine): return fail("Falta el motor de exportación")
	var name=d.name.validate_filename().replace(" ","_")
	if target=="Web": name="index"
	var dest=output.path_join(target+"-"+Model.uid().left(6))
	if DirAccess.make_dir_recursive_absolute(dest)!=OK: return fail("Carpeta de destino no disponible")
	var file=dest.path_join(name+"."+PLATFORMS[target][1])
	log.append("Compilando "+target)
	if not execute(engine,["--headless","--path",work,"--import"]): return false
	if not execute(engine,["--headless","--path",work,"--export-debug" if target=="Android" else "--export-release","Game",file]): return false
	if not FileAccess.file_exists(file): return fail("La plantilla no generó salida")
	if target=="Android":
		log.append("Firmando APK de prueba")
		if not sign_apk(file): return false
	if DirAccess.copy_absolute(work.path_join("licenses/credits.txt"),dest.path_join("CREDITOS.txt"))!=OK: return fail("Faltan créditos")
	result=file
	log.append("Listo · "+file)
	return true
