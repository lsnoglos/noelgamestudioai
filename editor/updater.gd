extends Window
## Releases include prereleases; never use GitHub's stable-only "latest" endpoint.
const API="https://api.github.com/repos/lsnoglos/noelgamestudioai/releases?per_page=100"
const UI=preload("res://editor/ui.gd")
const PREFIX="v0.2.0-alpha."
var home
var installed=""
var offered=""
var client:HTTPRequest
var info:Label
var check_button:Button
var install_button:Button
var rollback_button:Button

static func number_of(tag):
	if not tag is String or not tag.begins_with(PREFIX): return -1
	var suffix=tag.trim_prefix(PREFIX)
	if suffix.is_empty() or suffix.length()>9: return -1
	for ch in suffix:
		if ch not in "0123456789": return -1
	return int(suffix)

static func directory():
	return OS.get_executable_path().get_base_dir()

static func version_at(path):
	var f=path.path_join("version.json")
	if not FileAccess.file_exists(f): return ""
	var doc=JSON.parse_string(FileAccess.get_file_as_string(f))
	if doc is Dictionary and doc.get("schema")==1 and number_of(doc.get("tag"))>=0: return doc.tag
	return ""

static func available(releases,current):
	var best=""
	if not releases is Array: return best
	for item in releases:
		if not item is Dictionary or item.get("draft",true)!=false: continue
		var tag=item.get("tag_name","")
		if number_of(tag)<=maxi(number_of(current),number_of(best)): continue
		var names=[]
		for asset in item.get("assets",[]):
			if asset is Dictionary: names.append(asset.get("name",""))
		if names.has("NoelStudio-Update.json") and names.has("NoelStudio-core.zip") and names.has("NoelStudio-tools.zip") and names.has("SHA256SUMS.txt"):
			best=tag
	return best

static func portable():
	return OS.get_name()=="Windows" and FileAccess.file_exists(directory().path_join("NoelUpdate.ps1")) and number_of(version_at(directory()))>=0

func setup(owner_home):
	home=owner_home
	title="Actualizaciones de Noel Studio"
	exclusive=true
	transient=true
	min_size=Vector2i(480,310)
	close_requested.connect(queue_free)
	installed=version_at(directory())
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["top","left","right","bottom"]: margin.add_theme_constant_override("margin_"+edge,18)
	var body=UI.column(margin)
	UI.label(body,"Versión instalada · "+(installed if installed else "Desarrollo"),20)
	UI.label(body,"Actualizaciones oficiales de GitHub, incluyendo versiones Alpha. Los proyectos y herramientas adicionales se conservan.",14,UI.DIM,true)
	info=UI.label(body,"Consulta la disponibilidad de una nueva versión.",14,UI.DIM,true)
	var result=directory().path_join("update-result.txt")
	if FileAccess.file_exists(result): info.text=FileAccess.get_file_as_string(result).strip_edges().left(500)
	check_button=UI.action(body,"Buscar actualizaciones",check)
	install_button=UI.action(body,"Descargar e instalar",confirm_install,true)
	install_button.disabled=true
	rollback_button=UI.action(body,"Restaurar versión anterior",confirm_rollback)
	rollback_button.disabled=not portable() or not FileAccess.file_exists(directory().path_join(".noel-update/previous.txt"))
	client=HTTPRequest.new()
	add_child(client)
	client.timeout=25
	client.body_size_limit=8*1024*1024
	client.request_completed.connect(received)
	if not portable():
		check_button.disabled=true
		info.text="Actualización disponible solo desde la distribución portátil oficial de Windows."
	UI.action(body,"Cerrar",queue_free)

func check():
	offered=""
	install_button.disabled=true
	check_button.disabled=true
	info.text="Consultando las publicaciones oficiales…"
	var code=client.request(API,PackedStringArray(["Accept: application/vnd.github+json","User-Agent: NoelStudioUpdater"]))
	if code!=OK:
		check_button.disabled=false
		info.text="No se pudo iniciar la consulta."

func received(result,code,_headers,body):
	check_button.disabled=false
	if result!=HTTPRequest.RESULT_SUCCESS or code!=200:
		info.text="No se pudo consultar GitHub (HTTP "+str(code)+"). Vuelve a intentarlo."
		return
	var list=JSON.parse_string(body.get_string_from_utf8())
	if not list is Array:
		info.text="Respuesta de GitHub inválida."
		return
	offered=available(list,installed)
	if offered:
		info.text="Nueva versión: "+offered+". Solo se descargan los grupos que han cambiado. El editor se cerrará y volverá a abrir al terminar."
		install_button.disabled=false
	else: info.text="No hay una versión superior con paquete de actualización en el canal Alpha."

func confirm_install():
	if number_of(offered)<=number_of(installed): return
	confirm_action(false)

func confirm_rollback():
	confirm_action(true)

func confirm_action(rollback):
	var dialog=ConfirmationDialog.new()
	dialog.title="Restaurar versión" if rollback else "Instalar "+offered
	dialog.dialog_text="El editor se cerrará. El actualizador verificará los archivos y conservará un respaldo. Tus proyectos y modelos no se reemplazarán."
	dialog.ok_button_text="Continuar"
	add_child(dialog)
	dialog.confirmed.connect(launch.bind(rollback))
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func launch(rollback):
	if not portable() or home.current:
		info.text="Vuelve a Inicio después de guardar tu proyecto."
		return
	var args=PackedStringArray(["-NoProfile","-ExecutionPolicy","Bypass","-File",directory().path_join("NoelUpdate.ps1"),"-ParentPid",str(OS.get_process_id())])
	if rollback: args.append("-Rollback")
	else:
		if number_of(offered)<=number_of(installed): return
		args.append_array(PackedStringArray(["-Tag",offered]))
	var pid=OS.create_process("powershell.exe",args,true)
	if pid<=0:
		info.text="No se pudo abrir el instalador independiente de Windows."
		return
	get_tree().quit()
