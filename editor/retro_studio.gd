extends Window
const U=preload("res://editor/ui.gd")
const Cart=preload("res://editor/retro_cart.gd")
const Build=preload("res://exporters/retro_build.gd")
var cart=Cart.new()
var engine=Build.new()
var system=0
var focus_byte=0
var cells=[]
var offsets=[]
var offset
var value
var title_box
var detail
var status
var changed
var busy
var address
var rights
var worker
var panel
var actions=[]
var output
var action=""
var reveal
var installer_log=[]

func open(parent,id):
	system=id
	name="RetroStudio"
	title="Noel Retro Studio    /    "+Cart.SYSTEMS[id]
	theme=U.theme()
	transient=true
	exclusive=true
	min_size=Vector2i(930,604)
	parent.add_child(self)
	close_requested.connect(leave)
	var body=PanelContainer.new()
	add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_theme_stylebox_override("panel",U.box("101925",0,16))
	panel=U.column(body)
	var header=U.row(panel)
	U.label(header,"NOEL   /   RETRO",23,U.ACCENT)
	U.stretch(U.label(header,"    "+Cart.SYSTEMS[id]+"    •    "+", ".join(Cart.EXTS[id]),18))
	U.action(header,"Abrir ROM…",browse,true)
	U.action(header,"Cerrar",leave)
	var content=U.stretch(U.row(panel),true)
	var left=U.scroll_panel(content,288)
	U.section(left,"Cartucho")
	detail=U.label(left,"Abre una copia de tu juego. El original se mantiene intacto.",14,U.INK,true)
	title_box=LineEdit.new()
	title_box.placeholder_text="Nombre del juego"
	title_box.max_length=16
	left.add_child(title_box)
	U.section(left,"Reproductor sin conexión")
	U.label(left,"EmulatorJS 4.2.3 · "+Build.CORES[id]+"\nDescarga inicial de 304 MB. Requiere 7-Zip. Para APK instala Java y Android en Configuración.",13,U.DIM,true)
	U.action(left,"Instalar motor local",install)
	rights=U.check(left,"Puedo usar esta ROM",false,func(_v): refresh())
	for entry in [["Exportar APK","Android"],["Exportar Windows x64","Windows"]]:
		actions.append(U.action(left,entry[0],choose_folder.bind(entry[1]),true))
	U.label(left,"Emulación local. La compatibilidad depende del juego. Conserva toda la carpeta en Windows.",13,U.DIM,true)
	reveal=U.action(left,"Abrir carpeta de salida",func(): OS.shell_open(output.get_base_dir()))
	reveal.disabled=true
	var right=U.stretch(U.column(content),true)
	var bar=U.row(right)
	U.stretch(U.label(bar,"Memoria del archivo",18))
	U.action(bar,"Anterior",page.bind(-128))
	U.action(bar,"Siguiente",page.bind(128))
	var grid=GridContainer.new()
	grid.columns=17
	grid.add_theme_constant_override("h_separation",2)
	grid.add_theme_constant_override("v_separation",2)
	right.add_child(grid)
	U.label(grid,"HEX",12,U.DIM)
	for i in 16:
		var l=U.label(grid,"%02X"%i,12,U.DIM)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for row in 8:
		offsets.append(U.label(grid,"00000000",13,U.DIM))
		for col in 16:
			var b=U.action(grid,"--",select_byte.bind(row*16+col))
			b.add_theme_font_size_override("font_size",13)
			b.add_theme_stylebox_override("hover",U.box("39516b",4,4))
			b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			cells.append(b)
	changed=U.label(right,"",14,U.ACCENT)
	var toolbar=U.row(right)
	U.label(toolbar,"Dirección")
	offset=LineEdit.new()
	offset.max_length=8
	offset.custom_minimum_size.x=95
	toolbar.add_child(offset)
	offset.text_submitted.connect(func(_v): jump())
	U.action(toolbar,"Ir",jump)
	U.label(toolbar,"Byte")
	value=LineEdit.new()
	value.max_length=2
	value.custom_minimum_size.x=48
	toolbar.add_child(value)
	actions.append(U.action(toolbar,"Aplicar",apply_change))
	actions.append(U.action(toolbar,"Deshacer",undo))
	actions.append(U.action(right,"Guardar copia de ROM…",choose_folder.bind("ROM")))
	U.label(right,"Edición hexadecimal avanzada. Un byte incorrecto puede impedir el arranque. No se recalculan sumas internas ni se interpretan mapas automáticamente.",13,U.DIM,true)
	busy=ProgressBar.new()
	busy.custom_minimum_size.y=8
	busy.indeterminate=true
	busy.show_percentage=false
	panel.add_child(busy)
	busy.hide()
	status=U.label(panel,"Selecciona una ROM sin comprimir. Toda la edición ocurre en este equipo.",14,U.ACCENT,true)
	refresh()
	popup_centered(Vector2i(1020,681))

func refresh():
	var ready=not cart.info.is_empty()
	for b in actions: b.disabled=not ready or not rights.button_pressed
	var base=focus_byte&~127
	for j in 8: offsets[j].text="%08X"%(base+j*16)
	for j in 128:
		var pos=base+j
		var b=cells[j]
		b.disabled=pos>=cart.data.size()
		b.text="--" if b.disabled else "%02X"%cart.data[pos]
		b.add_theme_stylebox_override("normal",U.box("256659" if pos==focus_byte else ("855128" if cart.edits.has(pos) else "192736"),4,4))
	if not ready: return
	offset.text="%08X"%focus_byte
	value.text="%02X"%cart.data[focus_byte]
	changed.text="Original %02X   /   Actual %02X     •     %d bytes cambiados"%[cart.original[focus_byte],cart.data[focus_byte],cart.edits.size()]
	if not worker:
		for file in Build.files(Build.CORES[system]):
			if not FileAccess.file_exists(engine.runtime.path_join(file)):
				actions[0].disabled=true
				actions[1].disabled=true
				break

func leave():
	if worker: return
	if cart.edits: confirm("¿Cerrar y descartar la edición en memoria?",queue_free)
	else: queue_free()

func confirm(text,fn):
	var dialog=ConfirmationDialog.new()
	dialog.dialog_text=text
	dialog.confirmed.connect(fn)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered()

func browse():
	if worker: return
	if cart.edits: confirm("¿Abrir otro cartucho y descartar los cambios?",picker)
	else: picker()

func picker():
	var dialog=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.use_native_dialog=true
	for ext in Cart.EXTS[system]: dialog.add_filter("*."+ext,Cart.SYSTEMS[system])
	add_child(dialog)
	dialog.file_selected.connect(load_rom)
	dialog.canceled.connect(dialog.queue_free)
	dialog.file_selected.connect(func(_path): dialog.queue_free())
	dialog.popup_centered_ratio(.7)

func load_rom(path):
	if not cart.load_cart(path,system):
		status.text=cart.error
		return
	focus_byte=0
	detail.text=path.get_file().left(30)+"\n"+cart.info.details+"\n"+String.humanize_size(cart.data.size())+"  ·  SHA-256 "+cart.digest.left(10)+"…"
	detail.tooltip_text=cart.digest
	title_box.text=Build.title(cart.info.title if cart.info.title else path.get_file().get_basename()).left(16)
	rights.button_pressed=false
	status.text="Cabecera reconocida. Confirma el permiso de uso para editar o exportar. Si falta el motor, instálalo primero."
	refresh()

func select_byte(i):
	focus_byte=(focus_byte&~127)+i
	refresh()

func jump():
	if not cart.info: return
	if not offset.text.is_valid_hex_number(false) or offset.text.hex_to_int()>=cart.data.size() or offset.text.hex_to_int()<0:
		status.text="Dirección hexadecimal fuera del archivo."
		return
	focus_byte=offset.text.hex_to_int()
	refresh()

func page(step):
	if cart.info:
		focus_byte=clampi(focus_byte+step,0,cart.data.size()-1)
		refresh()

func apply_change():
	if worker: return
	if value.text.length()!=2 or not value.text.is_valid_hex_number(false) or not cart.edit(focus_byte,value.text.hex_to_int()):
		status.text="Usa dos dígitos diferentes del valor actual (00–FF). Máximo 4096 operaciones."
		return
	status.text="Cambio en memoria. El archivo original no se modifica."
	refresh()

func undo():
	if worker: return
	if cart.history: focus_byte=cart.history.back()[0]
	cart.undo()
	refresh()

func choose_folder(target):
	if worker: return
	var dialog=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_DIR
	dialog.use_native_dialog=true
	add_child(dialog)
	dialog.dir_selected.connect(func(dir):
		var label=title_box.text
		start(target,export_game.bind(target,dir,label))
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(.7)

func export_game(target,dir,label):
	if target=="ROM": return cart.save_copy(dir)
	return engine.output if engine.build(cart,target,dir,label) else ""

func install():
	if worker: return
	if OS.get_name()!="Windows":
		status.text="El instalador integrado requiere Windows."
		return
	confirm("Se descargará EmulatorJS 4.2.3 de GitHub. Requiere 7-Zip. Revisa las licencias de cada núcleo antes de distribuir.",func(): start("Instalación",install_sync))

func install_sync():
	installer_log=[]
	var seven=OS.get_environment("ProgramFiles").path_join("7-Zip/7z.exe")
	var curl=OS.get_environment("SystemRoot").path_join("System32/curl.exe")
	if not FileAccess.file_exists(seven) or not FileAccess.file_exists(curl): return ""
	var archive=ProjectSettings.globalize_path("user://retro-"+Crypto.new().generate_random_bytes(8).hex_encode()+".7z")
	var code=OS.execute(curl,["-fsSL","--max-time","900","--retry","1","https://github.com/EmulatorJS/EmulatorJS/releases/download/v4.2.3/4.2.3.7z","-o",archive],installer_log,true)
	if code==0 and FileAccess.get_sha256(archive)=="07d451bc06fa3ad04ab30d9b94eb63ac34ad0babee52d60357b002bde8f3850b":
		code=OS.execute(seven,["x","-y","-o"+engine.runtime.get_base_dir(),archive,"data/loader.js","data/emulator.min.*","data/compression/*","data/cores/fceumm-*","data/cores/snes9x-*","data/cores/mupen64plus_next-*","data/cores/reports/*.json"],installer_log,true)
	else: code=1
	DirAccess.remove_absolute(archive)
	if code: return ""
	for core in Build.CORES:
		for file in Build.files(core):
			if not FileAccess.file_exists(engine.runtime.path_join(file)): return ""
	return engine.runtime

func start(task,fn):
	action=task
	worker=Thread.new()
	status.text=task+" en curso…"
	busy.show()
	if worker.start(fn)!=OK:
		worker=null
		busy.hide()
		status.text="No se pudo iniciar la tarea."

func _process(_dt):
	if not worker or worker.is_alive(): return
	var result=worker.wait_to_finish()
	worker=null
	busy.hide()
	if result:
		status.text="Listo   ·   "+result
		if action!="Instalación":
			output=result
			reveal.disabled=false
	else:
		status.text="No se pudo completar. "+("Comprueba 7-Zip x64, curl y tu conexión." if action=="Instalación" else engine.error)
		status.tooltip_text=str(installer_log).right(440)
	refresh()

func _exit_tree():
	if worker: worker.wait_to_finish()
