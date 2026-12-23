extends PanelContainer
const U=preload("res://editor/ui.gd")
const F=preload("res://editor/tableau_factory.gd")
const T=preload("res://runtime/tableau.gd")
const Play=preload("res://runtime/playhouse.gd")
var app
var db
var view
var right
var levels
var msg
var prompt
var strip
var bar
var nav
var status
var preview
var actor_list
var syncing=false

func setup(host):
	app=host
	db=app.db
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_theme_stylebox_override("panel",U.box("0c151f",0,12))
	var main=U.column(self)
	bar=U.row(main)
	U.label(bar,"  NOEL   /   2.5D  ",18,U.ACCENT)
	U.action(bar,"Inicio",app.go_home)
	U.action(bar,"Guardar",app.save)
	U.action(bar,"Deshacer",travel.bind(true))
	U.action(bar,"Rehacer",travel.bind(false))
	status=U.stretch(U.label(bar,"",15,U.DIM))
	status.clip_text=true
	U.choice(bar,["Android","Windows","Linux","Web"],"Android",func(v): app.services.platform=v).size_flags_horizontal=SIZE_SHRINK_CENTER
	app.services.platform="Android"
	U.action(bar,"Exportar…",func(): app.choose(FileDialog.FILE_MODE_OPEN_DIR,[],app.services.export_game))
	U.action(bar,"▶   Probar   F5",play,true)
	var body=U.stretch(U.row(main),true)
	var left=U.scroll_panel(body,190)
	U.section(left,"01    Secuencia")
	levels=U.column(left)
	U.action(left,"+  Nueva área",add_level)
	U.section(left,"02    Añadir al centro")
	Play.load_art()
	for i in range(1,12):
		var btn=U.action(left,"   "+T.NAMES[i],insert.bind(i))
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
		var icon=AtlasTexture.new()
		if i<5:
			icon.atlas=Play.art[2]
			icon.region=Rect2(0,Play.JOINTS[T.actor(i,0).parts[0]][0],310,291)
		elif i!=10:
			icon.atlas=Play.art[3]
			var box=Play.BOXES[[0,4,5,6,7,8,8][i-5]]
			icon.region=Rect2(box[0],box[1],box[2],box[3])
		else: btn.text="  +    Botiquín"
		if icon.atlas:
			btn.icon=icon
			btn.add_theme_constant_override("icon_max_width",24)
		btn.tooltip_text="Añadir "+T.NAMES[i]+" al centro de la vista"
	var center=U.stretch(U.column(body),true)
	var tools=U.row(center)
	U.action(tools,"−",scale_view.bind(.8))
	U.action(tools,"+",scale_view.bind(1.25))
	U.action(tools,"Encuadrar",frame_all)
	U.action(tools,"Soldado",find_type.bind(0))
	U.action(tools,"Destino",find_type.bind(12))
	U.stretch(U.label(tools,""))
	U.action(tools,"Área",select.bind(-1))
	view=Play.new()
	center.add_child(view)
	U.stretch(view,true)
	view.picked.connect(select)
	view.moved.connect(move)
	view.mouse_default_cursor_shape=CURSOR_MOVE
	strip=Control.new()
	strip.custom_minimum_size.y=37
	center.add_child(strip)
	strip.draw.connect(draw_map)
	strip.gui_input.connect(map_input)
	U.label(center,"Arrastra una figura para moverla  ·  Fondo para recorrer  ·  Rueda para acercar",13,U.DIM,true)
	var cmd=U.row(center)
	prompt=LineEdit.new()
	prompt.placeholder_text="Ej.  2 zombis rápidos y 1 casa"
	cmd.add_child(prompt)
	U.stretch(prompt)
	U.action(cmd,"Añadir por texto",from_text)
	prompt.text_submitted.connect(func(_s): from_text())
	right=U.scroll_panel(body,236)
	msg=U.label(main,"",14,U.ACCENT)
	msg.clip_text=true
	reload_view()
	notify_text("Selecciona un personaje para cambiar su aspecto y movimiento. Pulsa F5 para jugar.")

func notify_text(s):
	if msg:
		msg.text=str(s).split("\n")[0]
		msg.tooltip_text=s

func _process(_dt):
	if not is_instance_valid(view): return
	strip.queue_redraw()
	status.text=("●  " if db.dirty else "")+db.data.name
	bar.get_child(3).disabled=db.undo_stack.is_empty()
	bar.get_child(4).disabled=db.redo_stack.is_empty()

func draw_map():
	var w=strip.size.x
	strip.draw_rect(Rect2(0,0,w,37),Color("192b39"))
	for o in view.session.scene.cast:
		var color=U.ACCENT if o.type==0 else (Color("ff8864") if o.type<5 else (Play.GOLD if o.type>=10 else U.DIM))
		strip.draw_circle(Vector2(o.x*w/T.W,18),5 if o.type<=4 else 3,color)
	strip.draw_rect(Rect2(view.origin*w/T.W,1,w*1100/T.W/view.zoom,35),U.ACCENT,false,2)

func map_input(e):
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventMouseMotion and e.button_mask):
		view.focus=clampf(e.position.x/strip.size.x*T.W,550/view.zoom,T.W-550/view.zoom)

func scale_view(ratio):
	view.zoom=clampf(view.zoom*ratio,.4,2.5)
	view.focus=clampf(view.focus,550/view.zoom,T.W-550/view.zoom)

func frame_all():
	view.zoom=.4
	view.focus=T.W*.5

func find_type(k):
	for i in view.session.scene.cast.size():
		if view.session.scene.cast[i].type==k: locate(i)

func locate(i):
	view.zoom=1
	view.focus=clampf(view.session.scene.cast[i].x,550,T.W-550)
	select(i)

func reload_view(i=-1):
	app.idx=clampi(app.idx,0,db.data.levels.size()-1)
	U.clear(levels)
	for j in db.data.levels.size():
		var a=db.data.levels[j]
		var btn=U.action(levels,"%02d   "%(j+1)+a.name,switch.bind(j),j==app.idx)
		btn.clip_text=true
		btn.tooltip_text=a.name
		btn.alignment=HORIZONTAL_ALIGNMENT_LEFT
	view.setup(db.data,app.idx,true,db.root)
	view.drag=-1
	select(i if i<view.session.scene.cast.size() else -1)

func switch(i):
	app.idx=i
	view.zoom=1
	view.focus=550
	reload_view()

func select(i):
	view.selected=i
	view.hover_pose=0
	U.clear(right)
	var a=db.data.levels[app.idx]
	var s=a.set
	var list=["Escena y misión"]
	for n in s.cast.size(): list.append("%02d   "%(n+1)+T.NAMES[s.cast[n].type])
	U.section(right,"03    Inspector")
	U.choice(right,list,list[i+1],func(v):
		if v==list[0]: select(-1)
		else: locate(list.find(v)-1))
	if i<0:
		U.section(right,"Proyecto")
		U.field(right,db.data.name,edit_identity.bind("name"))
		U.field(right,db.data.author,edit_identity.bind("author")).placeholder_text="Autoría"
		U.section(right,"Nombre del área")
		U.field(right,a.name,rename_area)
		U.section(right,"Panorama")
		U.choice(right,T.SCENES,T.SCENES[s.sky],func(v): set_scene(T.SCENES.find(v),"sky"))
		U.section(right,"Diálogo de entrada")
		var entry=TextEdit.new()
		entry.custom_minimum_size.y=99
		entry.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
		entry.text=s.intro
		right.add_child(entry)
		var area_id=app.idx
		entry.focus_exited.connect(func():
			if area_id==app.idx and entry.is_inside_tree() and entry.text!=s.intro: set_scene(entry.text,"intro"))
		U.section(right,"Objetivo mostrado")
		U.field(right,s.goal,set_scene.bind("goal"))
		U.check(right,"Disparar la cura",s.cure,set_scene.bind("cure"))
		U.action(right,"Duplicar área",add_level.bind(true))
		if db.data.levels.size()>1: U.action(right,"Eliminar área",remove_area)
		return
	var o=s.cast[i]
	U.label(right,T.NAMES[o.type],22)
	U.number(right,"Escala",o.scale,.6,1.7,.05,change.bind(i,"scale"))
	if o.type<=4:
		U.section(right,"Personaje articulado")
		for k in 4:
			U.label(right,T.PARTS[k],13,U.DIM)
			var looks=T.LOOKS.duplicate()
			var custom=o.parts[k] is String
			if custom: looks.append("Personalizado")
			U.choice(right,looks,looks.back() if custom else looks[o.parts[k]],func(v):
				if v=="Personalizado": return
				var parts=db.data.levels[app.idx].set.cast[i].parts.duplicate()
				parts[k]=T.LOOKS.find(v)
				change(parts,i,"parts"))
			var brush_row=U.row(right)
			U.stretch(U.action(brush_row,"Dibujar",draw_part.bind(i,k)))
			U.stretch(U.action(brush_row,"PNG…",import_part.bind(i,k)))
		var clips=["Reposo","Correr","Atacar"]
		U.choice(right,clips,clips[0],func(v): view.hover_pose=clips.find(v))
		U.number(right,"Rapidez",o.speed,25,240,1,change.bind(i,"speed"))
		U.number(right,"Vida",o.hp,1,80,1,change.bind(i,"hp"))
	if o.type in [5,6]:
		U.section(right,"Estructura modular")
		U.number(right,"Torres" if o.type==6 else "Tramos",o.modules,1,2 if o.type==6 else 4,1,change.bind(i,"modules"))
	var colors=["Original","Ocre","Turquesa","Carmesí","Malva"]
	U.choice(right,colors,colors[o.color],func(v): change(colors.find(v),i,"color"))
	U.action(right,"Centrar en la vista",locate.bind(i))
	if o.type not in [0,12]:
		U.action(right,"Duplicar",duplicate_item)
		U.action(right,"Eliminar",remove)

func draw_part(i,slot):
	var pad=preload("res://editor/tableau_paint.gd").new()
	pad.show_pad(self,i,slot)
	return pad

func import_part(i,slot):
	app.confirm("Usa una pieza PNG de tu autoría sobre fondo transparente. ¿Puedes incluirla en tu juego?",func():
		app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.png ; Pieza propia"],attach.bind(i,slot)))

func attach(path,i,slot):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>4194304 or f.get_length()<24: return notify_text("Usa un PNG de hasta 4 MB.")
	var buf=f.get_buffer(f.get_length())
	var img=Image.new()
	if buf.slice(16,20).hex_encode().hex_to_int()>1024 or buf.slice(20,24).hex_encode().hex_to_int()>1024 or img.load_png_from_buffer(buf)!=OK or not img.get_used_rect().has_area(): return notify_text("Usa un PNG con contenido de hasta 1024 × 1024.")
	var name=db.ingest(path,"png")
	if not name: return notify_text("No se pudo guardar el dibujo.")
	var key=name.get_basename()
	var d=db.data.duplicate(true)
	var w=img.get_width()
	var h=img.get_height()
	d.assets[key]={"label":"Pieza propia","role":"adorno","file":name,"sha256":key,"local":true,"license":"Creación propia","author":d.author,"frames":[[0,0,w,h]],"fps":1,"w":w,"h":h,"layer":9}
	d.levels[app.idx].set.cast[i].parts[slot]=key
	if apply(d,"Dibujo aplicado y articulado"): reload_view(i)

func apply(d,note):
	if not db.apply(d,note):
		notify_text(db.error)
		return false
	notify_text(note)
	return true

func edit_identity(v,key):
	var d=db.data.duplicate(true)
	d[key]=v
	apply(d,"Proyecto actualizado")

func rename_area(v):
	var d=db.data.duplicate(true)
	d.levels[app.idx].name=v
	if apply(d,"Área actualizada"): levels.get_child(app.idx).text="%02d   "%(app.idx+1)+v

func set_scene(v,key):
	var d=db.data.duplicate(true)
	d.levels[app.idx].set[key]=v
	if apply(d,"Escena actualizada"): view.session.scene[key]=v

func change(v,i,key):
	var d=db.data.duplicate(true)
	d.levels[app.idx].set.cast[i][key]=v
	if apply(d,"Cambios aplicados"):
		view.session.scene.cast[i][key]=v
		if key=="parts": select(i)

func move(i,x,y):
	var d=db.data.duplicate(true)
	var o=d.levels[app.idx].set.cast[i]
	if o.x==x and o.y==y: return
	o.x=x
	o.y=y
	if not apply(d,"Posición actualizada"): reload_view(i)

func add_level(clone=false):
	var d=db.data.duplicate(true)
	var a=d.levels[app.idx].duplicate(true) if clone else F.area(["Área nueva",0,"Comienza tu viaje","Llega a la baliza",[]])
	if clone:
		a.name+=" · copia"
		for l in a.layers: l.id=preload("res://runtime/model.gd").uid()
	d.levels.insert(app.idx+1,a)
	if apply(d,"Área añadida"): switch(app.idx+1)

func remove_area():
	var d=db.data.duplicate(true)
	d.levels.remove_at(app.idx)
	if apply(d,"Área eliminada"): switch(maxi(0,app.idx-1))

func append(items):
	var d=db.data.duplicate(true)
	var cast=d.levels[app.idx].set.cast
	cast.append_array(items)
	if apply(d,"Añadidos %d elementos  ·  Ctrl+Z para deshacer"%items.size()):
		reload_view(cast.size()-1)
		return true
	return false

func insert(k):
	append([T.actor(k,view.focus,489 if k in [5,6,7,8] else T.FLOOR_Y)])

func from_text():
	var plan=F.parse(prompt.text)
	if not plan:
		notify_text("Usa cantidades y nombres del panel izquierdo. Ejemplo: 2 errantes y 1 farol.")
		return
	if append(plan):
		prompt.clear()
		frame_all()

func remove():
	var i=view.selected
	if i<0 or view.session.scene.cast[i].type in [0,12]: return
	var d=db.data.duplicate(true)
	d.levels[app.idx].set.cast.remove_at(i)
	if apply(d,"Elemento eliminado"): reload_view()

func duplicate_item():
	if view.selected<0: return
	var p=db.data.levels[app.idx].set.cast[view.selected].duplicate(true)
	if p.type in [0,12]: return
	p.x=clampf(p.x+98,45,T.W-45)
	append([p])

func travel(back):
	db.travel(back)
	reload_view()

func play():
	if preview: return
	get_viewport().gui_release_focus()
	preview=Play.new()
	preview.exit_fn=stop
	app.add_child(preview)
	preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	preview.setup(db.data.duplicate(true),app.idx,false,db.root)
	hide()

func stop():
	if not preview: return
	preview.queue_free()
	preview=null
	show()

func shortcut(e):
	if preview or not e is InputEventKey or not e.pressed or e.echo: return
	if e.keycode==KEY_F5: play()
	if e.keycode==KEY_DELETE: remove()
	if e.ctrl_pressed:
		match e.keycode:
			KEY_S: app.save()
			KEY_Z: travel(true)
			KEY_Y: travel(false)
			KEY_D: duplicate_item()
