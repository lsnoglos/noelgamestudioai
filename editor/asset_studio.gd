extends Window
const UI=preload("res://editor/ui.gd")
const Bank=preload("res://editor/asset_bank.gd")
const View=preload("res://editor/asset_view.gd")
const Model=Bank.Model
const MODES=["Automático","Diseño libre · GGUF","Fotografía · TripoSR","Receta del asistente","Caballero","Rey de ajedrez","Zombi","Auto carbonizado","Tanqueta","Casa colonial","Catedral estilizada","Árbol incendiado","Camilla oxidada","Robot"]
const IDS=["auto","custom","photo","recipe","knight","king","zombie","wreck","tank","colonial","cathedral","tree","stretcher","robot"]
const STYLES=["Natural","Cobre","Nocturno"]
const RES=["Borrador","Estándar","Detalle"]
const TARGETS=["Android básico","Android medio","Android alto","PC modesta","PC dedicada"]
var s
var bank
var prompt
var selector
var style
var quality
var target
var status
var meter
var search
var results
var viewer=View.new()
var details
var preview
var photos=[]
var gallery
var clips
var controls
var local_folder=""
var current={}
var restored_recipe={}
var refresh_id=-1
var update_at=0
var insert
var log_line
var photo_row
var info
var component
var accent
var apply_color
var art_label
var loop_clip

func open(app):
	s=app.services
	bank=s.foundry
	title="Noel Asset Studio"
	transient=true
	exclusive=true
	min_size=Vector2i(945,568)
	size=Vector2i(mini(1300,app.get_window().size.x-36),mini(820,app.get_window().size.y-50))
	app.add_child(self)
	popup_centered()

func _ready():
	theme=UI.theme()
	close_requested.connect(queue_free)
	var bg=PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var all=UI.column(bg)
	var header=UI.row(all)
	UI.stretch(UI.label(header,"NOEL   /   ASSET STUDIO",21,UI.ACCENT))
	UI.label(header,"BIBLIOTECA LOCAL     •     BLENDER",12,UI.DIM)
	UI.action(header,"Generar o reutilizar",submit,true)
	UI.action(header,"Cerrar",queue_free)
	var row=UI.stretch(UI.row(all),true)
	var left=UI.scroll_panel(row,268)
	UI.section(left,"01    Diseño")
	prompt=TextEdit.new()
	prompt.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	prompt.custom_minimum_size.y=94
	prompt.placeholder_text="Ej. una camilla de hospital oxidada"
	left.add_child(prompt)
	selector=UI.choice(left,MODES,MODES[0],func(_v): describe_mode())
	info=UI.label(left,"",13,UI.DIM,true)
	describe_mode()
	UI.section(left,"02    Acabado y destino")
	style=UI.choice(left,STYLES,STYLES[0],func(_v):pass)
	var color_row=UI.row(left)
	apply_color=UI.check(color_row,"Color de acento",false,func(_v):pass)
	accent=ColorPickerButton.new()
	accent.color=Color("176b73")
	accent.edit_alpha=false
	accent.custom_minimum_size.x=56
	color_row.add_child(accent)
	target=UI.choice(left,TARGETS,TARGETS[1],func(_v):
		quality.select([0,1,2,0,2][target.selected])
		if local_folder: inspect(local_folder))
	quality=UI.choice(left,RES,RES[1],func(_v):pass)
	UI.section(left,"03    Referencias")
	UI.action(left,"Añadir imágenes…",choose_photos)
	UI.label(left,"Hasta 5. TripoSR usa la primera. Las demás sirven para comparar.",13,UI.DIM,true)
	photo_row=UI.row(left)
	UI.action(left,"Extraer color de las fotos",sample_palette)
	UI.action(left,"Quitar referencias",func(): photos.clear(); show_refs())

	UI.action(left,"Cancelar trabajo y cola",func():
		if bank.active: s.cancel()
		else: bank.stop())
	log_line=UI.label(left,"",13,UI.DIM,true)
	var mid=UI.stretch(UI.column(row),true)
	art_label=UI.label(mid,"Vista del recurso",17)
	var compare=UI.stretch(UI.row(mid),true)
	preview=TextureRect.new()
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size.x=130
	preview.hide()
	compare.add_child(UI.stretch(preview,true))
	compare.add_child(UI.stretch(viewer,true))
	UI.label(mid,"Izquierdo · girar     Derecho · mover     Rueda · zoom",12,UI.DIM,true)
	var tools=UI.row(mid)
	UI.action(tools,"Centrar",viewer.reset)
	UI.action(tools,"Comparar",func():preview.visible=not preview.visible if preview.texture else false)
	clips=UI.stretch(UI.row(tools))
	details=UI.label(mid,"Selecciona una versión o genera un diseño nuevo.",14,UI.DIM,true)
	controls=UI.row(mid)
	loop_clip=UI.check(mid,"Repetir el clip seleccionado en la partida",false,func(_v):pass)
	loop_clip.hide()
	insert=UI.action(mid,"Incorporar al proyecto",include_asset,true)
	insert.disabled=true
	var right=UI.scroll_panel(row,242)
	UI.section(right,"Versiones y biblioteca")
	search=UI.field(right,"",func(_t):pass)
	search.placeholder_text="Buscar por nombre o sinónimo"
	search.text_changed.connect(func(_t):update_at=Time.get_ticks_msec()+220)
	UI.action(right,"Abrir carpeta local",func():
		DirAccess.make_dir_recursive_absolute(bank.root)
		OS.shell_open(local_folder if local_folder else bank.root))
	gallery=UI.column(right)
	status=UI.label(all,"",14,UI.ACCENT,true)
	meter=ProgressBar.new()
	meter.custom_minimum_size.y=13
	meter.show_percentage=false
	all.add_child(meter)
	render_gallery()
	if bank.last: inspect(bank.last)

func describe_mode():
	if not info: return
	info.text=["Busca diseños locales. Para objetos nuevos usa GGUF o la primera foto.","Describe formas, materiales y movimiento. Requiere GGUF configurado.","Se estima una malla de la primera imagen. Requiere laboratorio instalado.","Usa la propuesta revisada de Modelos 3D."][selector.selected] if selector.selected<4 else "Plantilla local. El texto la identifica. Los ajustes controlan sus variantes."

func sample_palette():
	var sum=Vector3.ZERO
	var count=0
	for path in photos:
		var img=Image.load_from_file(path)
		if not img or img.is_empty(): continue
		img.resize(32,32)
		for y in range(4,28):
			for x in range(4,28):
				var pixel=img.get_pixel(x,y)
				if pixel.a<.7 or pixel.s<.18 or pixel.v<.12: continue
				sum+=Vector3(pixel.r,pixel.g,pixel.b)
				count+=1
	if not count:
		bank.notice="Añade una referencia con color distinguible."
		return
	sum/=count
	accent.color=Color(sum.x,sum.y,sum.z)
	apply_color.button_pressed=true
	bank.notice="Color medio de la zona central. Se aplica a pintura, oliva y piedra."

func show_refs():
	UI.clear(photo_row)
	preview.texture=null
	for i in photos.size():
		UI.action(photo_row,str(i+1),display_image.bind(photos[i]))
	if photos: display_image(photos[0])
	else: preview.hide()

func display_image(path):
	var tex=texture_at(path)
	if tex:
		preview.texture=tex
		preview.show()

func texture_at(path):
	if not FileAccess.file_exists(path): return null
	var img=Image.load_from_file(path)
	if not img or img.is_empty(): return null
	var longest=maxi(img.get_width(),img.get_height())
	if longest>640:
		img.resize(maxi(1,img.get_width()*640/longest),maxi(1,img.get_height()*640/longest))
	return ImageTexture.create_from_image(img)

func choose_photos():
	var dlg=FileDialog.new()
	dlg.access=FileDialog.ACCESS_FILESYSTEM
	dlg.file_mode=FileDialog.FILE_MODE_OPEN_FILES
	dlg.filters=PackedStringArray(["*.jpg,*.png,*.jpeg,*.webp ; Referencias"])
	dlg.use_native_dialog=true
	add_child(dlg)
	dlg.files_selected.connect(func(paths):
		for path in paths:
			var f=FileAccess.open(path,FileAccess.READ)
			if f and f.get_length()<=16777216 and not path in photos and photos.size()<5: photos.append(path)
		show_refs()
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	dlg.popup_centered_ratio(.75)

func submit():
	var kind=IDS[selector.selected]
	var opts={}
	if kind=="recipe":
		if restored_recipe: opts.recipe=restored_recipe
		elif s.is_model(s.proposal): opts.recipe=s.proposal.ops[0].recipe
		else: bank.notice="Prepara primero una propuesta con el asistente"; return
	if apply_color.button_pressed: opts.accent=accent.color.to_html(false)
	var label=prompt.text.strip_edges()
	if not label and selector.selected>=4: label=MODES[selector.selected]
	if not label and kind=="photo" and photos: label=photos[0].get_file().get_basename()
	var q=quality.selected
	if target.selected==0: q=0
	if bank.enqueue(label,kind,STYLES[style.selected].to_lower(),q,photos,opts):
		search.text=""
		update_at=Time.get_ticks_msec()

func version():
	return "android" if target.selected<4 else "pc"

func render_gallery():
	UI.clear(gallery)
	results=Bank.folder_entries(bank.root,search.text,32)
	if not results: UI.label(gallery,"Sin versiones para mostrar.",13,UI.DIM,true)
	for row in results:
		var b=UI.action(gallery,row.record.label,inspect.bind(row.dir))
		b.clip_text=true
		b.expand_icon=true
		b.icon=texture_at(row.dir.path_join("preview.png"))
		b.add_theme_constant_override("icon_max_width",58)
		b.custom_minimum_size.y=62
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text=row.record.label+" · "+row.dir.get_file()
		if row.dir==local_folder: b.add_theme_color_override("font_color",UI.ACCENT)

func inspect(folder):
	var record=Model.read(folder.path_join("index.json"))
	insert.disabled=true
	if not record or not Bank.intact(folder,record):
		bank.notice="Copia incompleta o modificada. Vuelve a generar."
		return
	if not viewer.load_asset(folder.path_join(version()+".glb")):
		bank.notice="Godot no pudo abrir el GLB"
		return
	local_folder=folder
	current=record
	art_label.text=record.label.left(46)
	var job=Model.read(folder.path_join("job.json"))
	var v=record.versions[version()]
	details.text="%s   ·   %d triángulos   ·   %d clips   ·   %.2f × %.2f × %.2f m"%[version().to_upper(),v.faces,v.godot_clips.size(),record.meters[0],record.meters[1],record.meters[2]]
	UI.clear(clips)
	UI.clear(controls)
	loop_clip.visible=not v.godot_clips.is_empty() and record.meta.role not in ["enemigo","jugador"]
	loop_clip.button_pressed=false
	if v.godot_clips:
		var items=["Detener"]+v.godot_clips
		UI.choice(clips,items,"Detener",viewer.play)
	var views=["Vistas","frente","perfil","dorso","arriba","preview"]
	UI.choice(controls,views,views[0],func(k):
		if k!="Vistas": display_image(folder.path_join(k+".png")))
	UI.action(controls,"Editar versión",restore.bind(job,folder))
	if job.has("plan"):
		var fields=[]
		for i in job.plan.parts.size(): fields.append(str(i+1)+" · "+job.plan.parts[i].name)
		var parts=UI.choice(controls,fields,fields[0],func(_v):pass)
		UI.action(controls,"Cambiar pieza",func():
			bank.enqueue(prompt.text,"custom",job.style,job.quality,[],{"plan":job.plan.duplicate(true),"replace":parts.selected}))
	insert.disabled=false

func restore(job,folder):
	restored_recipe=job.get("recipe",{})
	prompt.text=job.prompt
	selector.select(maxi(0,IDS.find(job.kind)))
	style.select(maxi(0,STYLES.find(job.style.capitalize())))
	quality.select(job.quality)
	apply_color.button_pressed=job.has("accent")
	if job.has("accent"): accent.color=Color(job.accent)
	photos.clear()
	for i in job.refs.size():
		var ext=job.refs[i].extension
		if ext in ["png","jpg","jpeg","webp"]: photos.append(folder.path_join("ref%d."%i+ext))
	show_refs()
	describe_mode()
	bank.notice="Cambia los ajustes y genera otra versión."

func include_asset():
	if not local_folder or not Bank.intact(local_folder,current): return
	if s.app.game or s.worker: bank.notice="Finaliza la prueba o exportación"; return
	var meta=current.meta.duplicate(true)
	if loop_clip.visible and loop_clip.button_pressed:
		if not viewer.player or not viewer.player.is_playing():
			bank.notice="Selecciona primero un clip para repetir"
			return
		meta.ambient_clip=viewer.player.current_animation
	s.import_glb(local_folder.path_join(version()+".glb"),meta)
	queue_free()

func _process(_dt):
	if not bank or not is_instance_valid(status): return
	meter.value=bank.percent
	status.text=bank.notice+"    ·    En espera "+str(bank.queue.size())
	log_line.text=bank.failure if bank.failure else ("Elige una versión para comparar o incorporar.")
	if refresh_id!=bank.sequence:
		refresh_id=bank.sequence
		render_gallery()
		if bank.last and bank.last!=local_folder: inspect(bank.last)
	elif update_at>0 and Time.get_ticks_msec()>=update_at:
		update_at=0
		render_gallery()
