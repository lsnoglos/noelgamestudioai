extends Control
const UI=preload("res://editor/ui.gd")
const M=preload("res://runtime/model.gd")
const DB=preload("res://editor/storage.gd")
const F=preload("res://editor/platforms.gd")
const NLS=preload("res://editor/nls.gd")
const Updater=preload("res://editor/updater.gd")
var frame
var recent
var items=[]
var status
var current
var term=""
var sort_by="Recientes"

func _ready():
	theme=UI.theme()
	get_window().min_size=Vector2i(1080,650)
	get_window().files_dropped.connect(func(paths):
		if paths.size() and not current: open(paths[0]))
	landing()
	var args=OS.get_cmdline_user_args()
	if args.size()==1 and args[0].ends_with(".nls"): open(args[0])

func landing():
	if current:
		remove_child(current)
		current.queue_free()
		current=null
	get_tree().auto_accept_quit=true
	if frame: UI.clear(frame)
	else:
		frame=MarginContainer.new()
		frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		for edge in ["top","bottom","left","right"]: frame.add_theme_constant_override("margin_"+edge,34)
		add_child(frame)
	frame.show()
	var v=UI.column(frame)
	v.add_theme_constant_override("separation",17)
	var brand=UI.row(v)
	UI.label(brand,"NOEL",30,UI.ACCENT)
	UI.label(brand,"  GAME STUDIO AI",25)
	UI.stretch(UI.label(brand,"    /    2D   +   3D",15,UI.DIM))
	UI.label(brand,"Imaginar.   Construir.   Probar.   Exportar.",14,UI.DIM)
	var h=UI.row(v)
	UI.stretch(h,true)
	h.add_theme_constant_override("separation",20)
	var left=UI.scroll_panel(h,288)
	UI.section(left,"Crear")
	UI.action(left,"Crear videojuego 2D",wizard.bind("2D"),true)
	UI.action(left,"Crear aventura 2.5D",func(): start(preload("res://editor/tableau_factory.gd").create(false),"Propiedades"))
	UI.action(left,"León · Ceniza y luz   /   2.5D",open_tableau,true)
	UI.action(left,"Crear videojuego 3D",wizard.bind("3D"),true)
	UI.action(left,"Abrir proyecto…",choose)
	UI.section(left,"Noel Retro Studio")
	for system in 3:
		UI.action(left,"Editar ROM · "+preload("res://editor/retro_cart.gd").SYSTEMS[system],open_retro.bind(system))
	UI.section(left,"Plantillas y demostraciones")
	UI.action(left,"Plataformas · plantilla",new2.bind(true))
	UI.action(left,"Noel Adventure   /   2D",open.bind("res://examples/NoelAdventure.noel"))
	UI.action(left,"Noel Racing   /   3D",func(): start(preload("res://editor/racing.gd").create(),"Mundos"),true)
	UI.action(left,"Noel Combat   /   3D",func(): start(preload("res://editor/combat_arena.gd").create(),"Mundos"),true)
	UI.action(left,"León · Ceniza   /   Jugar demo",func():
		var demo=preload("res://runtime/leon.gd").new()
		frame.hide()
		demo.exit_game=func():
			demo.queue_free()
			frame.show()
		add_child(demo))
	UI.action(left,"Ajedrez LR   /   2D",open_chess)
	UI.action(left,"Bosque abandonado   /   3D",open.bind("res://examples/Bosque.noel"))
	UI.section(left,"Recursos y sistema")
	var version=Updater.version_at(Updater.directory())
	UI.label(left,version if version else "Versión de desarrollo",13,UI.DIM)
	UI.action(left,"Buscar actualizaciones",show_updates)
	for pair in [["Biblioteca 2D","Personajes"],["Biblioteca 3D","Recursos 3D"],["Modelos locales","Asistente IA"],["Configuración y hardware","Configuración"],["Dependencias","Configuración"]]:
		UI.action(left,pair[0],func():
			var d=F.create("Mi juego 2D") if pair[1]=="Personajes" else M.create("Mi juego 3D")
			start(d,pair[1],false)
			if pair[0]=="Dependencias": current.inspector.get_parent().set_deferred("scroll_vertical",5000))
	var right=UI.column(h)
	UI.stretch(right,true)
	var header=UI.row(right)
	UI.stretch(UI.label(header,"Proyectos recientes",23))
	items=M.read(NLS.INDEX).get("items",[])
	if items: UI.action(header,"Continuar último",open.bind(items[0].path),true)
	var search=UI.row(right)
	var query=LineEdit.new()
	query.text=term
	query.placeholder_text="Buscar por nombre o ubicación"
	search.add_child(UI.stretch(query))
	query.text_changed.connect(func(s):
		term=s
		refresh())
	UI.choice(search,["Recientes","Nombre","Modalidad"],sort_by,func(s):
		sort_by=s
		refresh())
	if FileAccess.file_exists("user://recovery/last.txt"):
		var path=FileAccess.get_file_as_string("user://recovery/last.txt")
		if FileAccess.file_exists(path): UI.action(right,"Recuperar edición pendiente   /   "+path.get_file(),open.bind(path))
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(UI.stretch(scroll,true))
	recent=UI.stretch(UI.column(scroll))
	status=UI.label(v,"NLS  1    ·    Guardado local    ·    Los modelos se inician solo al usarlos",14,UI.DIM)
	refresh()

func show_updates():
	if current: return
	var popup=Updater.new()
	add_child(popup)
	popup.setup(self)
	popup.popup_centered(Vector2i(540,340))
	if Updater.portable(): popup.check()

func refresh():
	UI.clear(recent)
	var all=items.duplicate()
	if sort_by!="Recientes":
		var k="name" if sort_by=="Nombre" else "mode"
		all.sort_custom(func(a,b):return a[k]<b[k])
	for item in all:
		if term.to_lower() not in (item.name+item.path).to_lower(): continue
		var panel=PanelContainer.new()
		recent.add_child(panel)
		var line=UI.row(panel)
		var thumb="user://preview-"+item.id+".png"
		if not FileAccess.file_exists(thumb): thumb="res://assets/preview"+item.mode+".png"
		if FileAccess.file_exists(thumb):
			var t=TextureRect.new()
			t.custom_minimum_size=Vector2(112,72)
			t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var image=Image.new()
			if image.load_png_from_buffer(FileAccess.get_file_as_bytes(thumb))==OK: t.texture=ImageTexture.create_from_image(image)
			line.add_child(t)
		else: UI.label(line,item.mode+"   ",26,UI.ACCENT)
		var info=UI.stretch(UI.column(line))
		UI.label(info,item.name+"   /   "+item.mode+"   ·   NLS "+str(int(item.format)),16).clip_text=true
		UI.label(info,"Creado "+item.created.left(10)+"    ·    Modificado "+item.modified+" UTC",12,UI.DIM).clip_text=true
		var path=UI.label(info,item.path,12,UI.DIM)
		path.clip_text=true
		path.tooltip_text=item.path
		var recovery="user://work/"+item.id+"/recovery.auto"
		if FileAccess.file_exists(recovery) and FileAccess.get_modified_time(recovery)>FileAccess.get_modified_time(item.path):
			UI.action(line,"Recuperar",open.bind(recovery))
		UI.action(line,"Abrir",open.bind(item.path))
		UI.action(line,"Duplicar",open.bind(item.path,true))
		UI.action(line,"Retirar",retire.bind(item,false)).tooltip_text="Quitar solamente esta referencia"
		UI.action(line,"Papelera",retire.bind(item,true))
	if not recent.get_child_count():
		UI.section(recent,"Empieza con una escena editable")
		UI.label(recent,"Crea un proyecto o abre una demostración. Al guardar, podrás continuar desde aquí.",16,UI.DIM,true)
		var previews=UI.row(recent)
		for demo in [["NoelAdventure","Bosque de la aventura y fortaleza","2D"],["Bosque","Bosque abandonado","3D"]]:
			var card=PanelContainer.new()
			previews.add_child(UI.stretch(card))
			var col=UI.column(card)
			var src="res://assets/preview"+demo[2]+".png"
			if FileAccess.file_exists(src):
				var img=Image.new()
				img.load_png_from_buffer(FileAccess.get_file_as_bytes(src))
				var picture=TextureRect.new()
				picture.custom_minimum_size.y=190
				picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
				picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
				picture.texture=ImageTexture.create_from_image(img)
				col.add_child(picture)
			UI.section(col,demo[2]+"    /    Demostración")
			UI.action(col,demo[1],open.bind("res://examples/"+demo[0]+".noel"))

func retire(item,trash):
	if trash:
		var dlg=ConfirmationDialog.new()
		dlg.dialog_text="¿Mover a la papelera el proyecto "+item.path+"? Sus copias se conservan."
		dlg.confirmed.connect(func():
			if OS.move_to_trash(item.path)==OK: retire(item,false)
			else: status.text="No se pudo mover el archivo")
		add_child(dlg)
		dlg.popup_centered()
		return
	items.erase(item)
	var f=FileAccess.open(NLS.INDEX,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"items":items}))
	refresh()

func choose():
	var dialog=FileDialog.new()
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters=PackedStringArray(["*.nls,*.noel,*.auto,*.bak ; Proyectos y respaldos"])
	dialog.use_native_dialog=true
	dialog.file_selected.connect(open)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered_ratio(.7)

func open(path,duplicate_project=false):
	var db=DB.new()
	if not db.open(path):
		if current: current.message(db.error)
		else: status.text=db.error
		return
	if path.ends_with(".nls"): print("NLS open | ",db.data.mode," | ",db.data.name)
	if duplicate_project:
		db.data.id=M.uid()
		db.data.name+=" · copia"
		db.data.created=Time.get_datetime_string_from_system(true)
	if not path.ends_with(".nls") or duplicate_project:
		if path.begins_with("res://"):
			db.root=""
			db.data.id=M.uid()
			db.data.created=Time.get_datetime_string_from_system(true)
		db.path=""
		db.dirty=not path.begins_with("res://")
	enter(db,"Propiedades")

func start(d,page,dirty=true):
	var db=DB.new()
	db.adopt(d)
	db.dirty=dirty
	enter(db,page)

func enter(db,page):
	if current:
		remove_child(current)
		current.queue_free()
	frame.hide()
	current=load("res://editor/main.tscn").instantiate()
	current.db=db
	current.home=self
	add_child(current)
	current.navigate(page)

func wizard(mode):
	var popup=preload("res://editor/wizard.gd").new()
	add_child(popup)
	popup.setup(self,mode)
	popup.popup_centered(Vector2i(857,594))
	return popup

func new2(template=false):
	var dialog=ConfirmationDialog.new()
	dialog.title="Crear un juego 2D"
	dialog.ok_button_text="Crear proyecto"
	dialog.cancel_button_text="Cancelar"
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	dialog.add_child(scroll)
	var form=UI.stretch(UI.column(scroll))
	var d=F.create("Mi juego 2D")
	var a=d.levels[0]
	for pair in [["Nombre","name"],["Descripción","description"],["Género","genre"],["Estilo artístico","style"]]:
		UI.label(form,pair[0],13,UI.DIM)
		UI.field(form,d[pair[1]],func(v):d[pair[1]]=v)
	var choices=["Vacío","Plataformas","Bosque","Fortaleza"]
	var setting={"template":choices[int(template)]}
	UI.choice(form,choices,setting.template,func(v):setting.template=v)
	UI.choice(form,["Seguimiento","Fija"],a.camera,func(v):a.camera=v)
	UI.choice(form,["Android + Windows","Android","Windows","Web"],"Android + Windows",func(v):d.platforms=Array(v.split(" + ")))
	for item in [["Ancho de pantalla",d.graphics,"width",480,3840],["Alto de pantalla",d.graphics,"height",320,2160],["Ancho del mundo",a,"width",1280,100000],["Alto del mundo",a,"height",720,50000],["Cuadrícula",a,"grid",1,512]]:
		var dst=item[1]
		UI.number(form,item[0],dst[item[2]],item[3],item[4],1,func(v):dst[item[2]]=v)
	UI.label(form,"La orientación se determina por las dimensiones de pantalla.",13,UI.DIM)
	dialog.confirmed.connect(func():
		get_viewport().gui_release_focus()
		if not d.name.strip_edges(): d.name="Mi juego 2D"
		if setting.template!="Vacío": F.build(d,0,"Básico" if setting.template=="Plataformas" else setting.template)
		start(d,"Mundos"))
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered(Vector2i(495,605))

func open_tableau():
	start(preload("res://editor/tableau_factory.gd").create(),"Propiedades",false)

func open_chess():
	start(F.chess(),"Propiedades")

func open_retro(system):
	var retro=preload("res://editor/retro_studio.gd").new()
	retro.open(self,system)
	return retro
