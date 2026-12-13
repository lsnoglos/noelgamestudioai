extends Window
const UI=preload("res://editor/ui.gd")
const M=preload("res://runtime/model.gd")
const F=preload("res://editor/platforms.gd")
const Art=preload("res://runtime/sprites.gd")
var app
var frames=[]
var index=0
var layer=0
var tool="Pincel"
var ink
var brush
var canvas
var heading
var w
var h
var fps
var role="patrulla"
var params
var defaults=F.preset(role)
var label
var notice
var preview
var cols
var rows
var elapsed=0.0
var rights
var loop=true
var order
var clip="reposo"
var clips={}
var previous=[]
var key=""

func _ready():
	title="Noel Character Studio 2D"
	close_requested.connect(queue_free)
	transient=true
	exclusive=true
	min_size=Vector2i(840,545)
	var margin=MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,12)
	var row=UI.row(margin)
	var left=UI.scroll_panel(row,230)
	UI.section(left,"Lienzo")
	w=UI.number(left,"Ancho",64,4,1024,1,noop)
	h=UI.number(left,"Alto",64,4,1024,1,noop)
	UI.action(left,"Crear lienzo",blank)
	UI.action(left,"Redimensionar todo",resize_all)
	UI.section(left,"Plantillas")
	var keys=app.db.data.assets.keys().filter(func(k):return app.db.data.assets[k].role in F.V.ENEMIES+["jugador","adorno"])
	var entries=keys.map(func(k):return app.db.data.assets[k].label)
	var pick=UI.choice(left,entries,entries[0],noop)
	UI.action(left,"Cargar plantilla",func():from_template(keys[pick.selected]))
	UI.section(left,"Spritesheet")
	cols=UI.number(left,"Columnas",1,1,128,1,noop)
	rows=UI.number(left,"Filas",1,1,128,1,noop)
	UI.action(left,"Importar imagen…",file.bind(false))
	UI.action(left,"Exportar tira PNG…",file.bind(true))
	UI.section(left,"Capas")
	UI.action(left,"Añadir capa",add_layer)
	UI.action(left,"Cambiar capa",next_layer)
	UI.action(left,"Espejo horizontal",mirror)
	var mid=UI.stretch(UI.column(row),true)
	heading=UI.label(mid,"",14,UI.ACCENT)
	var tools=UI.row(mid)
	UI.choice(tools,["Pincel","Borrar","Rellenar","Muestra"],tool,func(v):tool=v)
	ink=ColorPickerButton.new()
	ink.color=Color("ffbf56")
	ink.custom_minimum_size.x=55
	tools.add_child(ink)
	brush=UI.number(tools,"px",3,1,64,1,noop)
	canvas=preload("res://editor/pixels.gd").new()
	canvas.studio=self
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mid.add_child(UI.stretch(canvas,true))
	var buttons=UI.row(mid)
	UI.action(buttons,"‹",advance.bind(-1))
	UI.action(buttons,"›",advance.bind(1))
	UI.action(buttons,"Duplicar",duplicate_frame)
	UI.action(buttons,"Quitar",remove_frame)
	UI.action(buttons,"Teñir",tint)
	notice=UI.label(mid,"Color con botón izquierdo · derecho para borrar",12,UI.DIM,true)
	var right=UI.scroll_panel(row,248)
	preview=TextureRect.new()
	preview.custom_minimum_size.y=92
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right.add_child(preview)
	label=UI.field(right,"Mi criatura",noop)
	fps=UI.number(right,"FPS",8,1,40,1,noop)
	UI.check(right,"Repetir",true,func(v):loop=v)
	UI.choice(right,["reposo","correr","salto","daño","ataque","derrota"],clip,func(v):clip=v)
	order=UI.field(right,"",noop)
	order.placeholder_text="Orden, p. ej. 1,2,3,2"
	UI.action(right,"Asignar animación",assign_clip)
	UI.section(right,"Comportamiento")
	UI.choice(right,F.V.ROLES,role,set_role)
	params=UI.column(right)
	set_role(role)
	rights=UI.field(right,"Sin confirmar",noop)
	rights.tooltip_text="Indica tu licencia o permiso para poder exportar el juego"
	UI.action(right,"Guardar en biblioteca",store,true)
	blank()

func noop(_value): pass
func image(): return frames[index][layer]
func composite(i=-1):
	var stack=frames[index if i<0 else i]
	var result=stack[0].duplicate()
	for j in range(1,stack.size()): result.blend_rect(stack[j],Rect2i(Vector2i.ZERO,result.get_size()),Vector2i.ZERO)
	return result
func empty(width,height):
	return Image.create(width,height,false,Image.FORMAT_RGBA8)
func sync():
	var src=image()
	w.value=src.get_width()
	h.value=src.get_height()
	heading.text="Fotograma %d / %d   ·   Capa %d / %d   ·   %d × %d"%[index+1,frames.size(),layer+1,frames[index].size(),w.value,h.value]
	elapsed=0
	canvas.redraw()

func blank():
	frames=[[empty(w.value,h.value)]]
	index=0
	layer=0
	clips={}
	sync()

func fits(count,width,height,nlayers):
	if count>128 or width*count>8192 or width*height*count*nlayers>16777216:
		notice.text="Supera el límite de fotogramas, ancho de tira o memoria"
		return false
	return true
func resize_all():
	if not fits(frames.size(),w.value,h.value,frames[0].size()): return
	for stack in frames:
		for src in stack: src.resize(w.value,h.value,Image.INTERPOLATE_NEAREST)
	sync()
func advance(dir):
	index=posmod(index+dir,frames.size())
	sync()
func add_layer():
	if not fits(frames.size(),image().get_width(),image().get_height(),frames[0].size()+1): return
	for stack in frames: stack.append(empty(image().get_width(),image().get_height()))
	layer=frames[0].size()-1
	sync()
func next_layer():
	layer=(layer+1)%frames[0].size()
	sync()
func mirror():
	image().flip_x()
	sync()
func tint():
	for stack in frames:
		var src=stack[layer]
		for y in src.get_height():
			for x in src.get_width():
				var col=src.get_pixel(x,y)
				if col.a>0: src.set_pixel(x,y,Color(ink.color*col.v,col.a))
	sync()
func duplicate_frame():
	if not fits(frames.size()+1,image().get_width(),image().get_height(),frames[0].size()): return
	frames.insert(index+1,frames[index].map(func(src):return src.duplicate()))
	index+=1
	clips={}
	sync()
func remove_frame():
	if frames.size()<=1: return
	frames.remove_at(index)
	index=mini(index,frames.size()-1)
	clips={}
	sync()

func from_template(k):
	var entry=app.db.data.assets[k]
	var src=app.stage.art.texture(entry)
	if not src: return
	var atlas=src.get_image()
	atlas.convert(Image.FORMAT_RGBA8)
	frames=[]
	for i in entry.frames.size(): frames.append([atlas.get_region(Rect2i(Art.frame(entry,i)))])
	index=0
	layer=0
	clips=entry.get("clips",{}).duplicate(true)
	rights.text=entry.license
	fps.value=entry.fps
	sync()
func file(saving):
	var dlg=FileDialog.new()
	dlg.access=FileDialog.ACCESS_FILESYSTEM
	dlg.use_native_dialog=true
	dlg.file_mode=FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	dlg.filters=PackedStringArray(["*.png"] if saving else ["*.png,*.jpg,*.jpeg,*.webp ; Imagen"])
	if saving:
		dlg.current_file="sprites.png"
		dlg.file_selected.connect(func(path):notice.text="PNG guardado" if sheet().save_png(path)==OK else "No se guardó")
	else: dlg.file_selected.connect(import_image)
	add_child(dlg)
	dlg.popup_centered_ratio(.7)

func import_image(path):
	var src=Image.load_from_file(path)
	if not src: return
	var nx=int(cols.value)
	var ny=int(rows.value)
	var width=src.get_width()/nx
	var height=src.get_height()/ny
	if src.get_width()%nx or src.get_height()%ny or width>1024 or height>1024 or not fits(nx*ny,width,height,1):
		notice.text="Revisa filas y columnas. Máximo 1024 px por fotograma."
		return
	src.convert(Image.FORMAT_RGBA8)
	frames=[]
	for y in ny:
		for x in nx: frames.append([src.get_region(Rect2i(x*width,y*height,width,height))])
	label.text=path.get_file().get_basename()
	rights.text="Sin confirmar"
	index=0
	layer=0
	clips={}
	sync()
func assign_clip():
	var list=[]
	for n in order.text.split(",",false):
		if not n.strip_edges().is_valid_int() or int(n)<1 or int(n)>frames.size():
			notice.text="Usa índices de 1 a "+str(frames.size())
			return
		list.append(int(n)-1)
	clips[clip]=list if list else range(frames.size())
	elapsed=0
	notice.text=clip+" · "+str(clips[clip])
func _process(dt):
	if not frames: return
	var seq=clips.get(clip,range(frames.size()))
	var i=int(elapsed*fps.value)
	elapsed+=dt
	if i==int(elapsed*fps.value) and preview.texture and i>0: return
	i=int(elapsed*fps.value)
	preview.texture=ImageTexture.create_from_image(composite(seq[i%seq.size() if loop else mini(i,seq.size()-1)]))

func sheet():
	var size=image().get_size()
	var atlas=empty(size.x*frames.size(),size.y)
	for i in frames.size():
		atlas.blit_rect(composite(i),Rect2i(Vector2i.ZERO,size),Vector2i(i*size.x,0))
	return atlas
func set_role(v):
	role=v
	defaults=F.preset(v)
	UI.clear(params)
	for k in defaults:
		UI.number(params,app.panel.bindings.get(k,k),defaults[k],0,100000,.01 if k in ["phase","interval","buffer","grace"] else 1,func(value):defaults[k]=value)

func store():
	var file=ProjectSettings.globalize_path("user://"+M.uid()+".png")
	var src=sheet()
	if not src.get_used_rect().has_area() or src.save_png(file)!=OK:
		notice.text="Dibuja o importa contenido antes de guardar"
		return
	var name=app.db.ingest(file,"png")
	DirAccess.remove_absolute(file)
	if not name: return
	var size=image().get_size()
	var rects=[]
	for i in frames.size(): rects.append([i*size.x,0,size.x,size.y])
	var entry={"label":label.text,"role":role,"defaults":defaults.duplicate(),"file":name,"local":true,"sha256":name.get_basename(),"author":app.db.data.author,"license":rights.text,"frames":rects,"fps":fps.value,"loop":loop,"clips":clips,"w":size.x,"h":size.y,"layer":9 if role=="jugador" else 8,"tags":"personalizado"}
	key="sprite_"+M.uid()
	var d=app.db.data.duplicate(true)
	d.assets[key]=entry
	if M.check(d):
		notice.text=M.check(d)
		return
	app.filter.text=""
	app.commit(d,"Sprite añadido · "+label.text)
	app.palette.get_parent().set_deferred("scroll_horizontal",1000000)
	queue_free()
