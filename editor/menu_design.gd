extends Control
var app
var drag=false
var center=Vector2.ZERO
var race_preview=preload("res://runtime/race_ui.gd").new()
var native_menu=true
var race_selected="new"

func _gui_input(e):
	if app.db.data.has("racing") and native_menu:
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			var id=race_preview.hit(e.position)
			if id:
				race_selected=id
				app.panel.draw()
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			var ids=preview.elements.keys()
			ids.reverse()
			for i in ids:
				var elem=preview.elements[i]
				if elem.get_rect().has_point(e.position) and items()[i].type!="Fondo":
					current=i
					moving=i
					grab=e.position-elem.position
					return
		elif moving>=0:
			var elem=preview.elements[moving]
			var pos=((elem.position+elem.size*.5)/size).clamp(Vector2.ZERO,Vector2.ONE)
			var copy=app.db.data.duplicate(true)
			copy.menu.items[moving].x=pos.x
			copy.menu.items[moving].y=pos.y
			moving=-1
			app.commit(copy,"Posición de interfaz",false)
			return
	if moving>=0 and e is InputEventMouseMotion:
		var elem=preview.elements[moving]
		elem.position=(e.position-grab).clamp(Vector2.ZERO,(size-elem.size).max(Vector2.ZERO))
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed: drag=Rect2(center-Vector2(156,110),Vector2(312,220)).has_point(e.position)
		elif drag:
			drag=false
			var d=app.db.data.duplicate(true)
			d.menu.x=clampf(center.x/size.x,.22,.78)
			d.menu.y=clampf(center.y/size.y,.23,.77)
			app.commit(d,"Anclaje de menú",false)
	if drag and e is InputEventMouseMotion:
		center=e.position.clamp(Vector2(156,110),size-Vector2(156,110))
		queue_redraw()

func _draw():
	var d=app.db.data
	if d.has("racing") and native_menu:
		draw_rect(Rect2(Vector2.ZERO,size),Color("101922"))
		return
	if not drag: center=Vector2(d.menu.x,d.menu.y)*size
	draw_rect(Rect2(Vector2.ZERO,size),Color("253e42"))
	var font=ThemeDB.fallback_font
	draw_string(font,Vector2(22,32),"Arrastra el menú para cambiar su anclaje",0,-1,15)
	draw_rect(Rect2(center-Vector2(156,110),Vector2(312,220)),Color("10202b"))
	draw_string(font,center+Vector2(-137,-58),d.name,0,274,22)
	draw_string(font,center+Vector2(-137,-22),d.goal,0,274,14)
	draw_string(font,center+Vector2(-137,16),d.difficulties[0].name,0,274,16)
	draw_rect(Rect2(center+Vector2(-136,35),Vector2(272,46)),Color(d.menu.accent))
	draw_string(font,center+Vector2(-128,65),d.menu.play,1,256,16,Color("0a1723"))

const UI=preload("res://editor/ui.gd")
const W=preload("res://runtime/widgets.gd")
var preview=W.new()
var current=0
var page="menu"
var moving=-1
var grab=Vector2.ZERO

func _ready():
	add_child(preview)
	add_child(race_preview)
	race_preview.hide()
	resized.connect(func():race_preview.queue_redraw())

func items():
	return app.db.data.menu.get("items",[])

func refresh():
	var native=app.db.data.has("racing") and native_menu
	race_preview.visible=native
	preview.visible=not native
	if native:
		race_preview.preview_doc=app.db.data
		race_preview.preview_selection=race_selected
		race_preview.queue_redraw()
	else: preview.build(app.db.data,app.db.root,page)
	queue_redraw()

func add_element(kind):
	var copy=app.db.data.duplicate(true)
	if not copy.menu.has("items"): copy.menu.items=[]
	current=copy.menu.items.size()
	var back=kind=="Fondo"
	copy.menu.items.append({"type":kind,"screen":page,"text":kind if kind!="Botón" else "Jugar","x":.5,"y":.5 if back else .18,"w":1.0 if back else .32,"h":1.0 if back else .12,"picture":"","font":"Sans","px":19,"color":"#ffffff","fill":"#195260","end":"#112136","border":"#75dfcb","stroke":0,"raised":false,"shadow":false,"alpha":1.0,"gradient":false,"command":"start","metric":"Puntos"})
	app.commit(copy,"Elemento añadido",false)

func update(k,v):
	var copy=app.db.data.duplicate(true)
	var item=copy.menu.items[current]
	if k=="remove": copy.menu.items.remove_at(current)
	elif k=="license": copy.menu.pictures[item.picture].license=v
	else: item[k]=v
	app.commit(copy,"Diseño de interfaz",false)

func import_image(path):
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>33554432: return app.message("PNG de hasta 32 MiB")
	var bytes=f.get_buffer(f.get_length())
	if bytes.size()<24 or bytes.slice(16,20).hex_encode().hex_to_int()>4096 or bytes.slice(20,24).hex_encode().hex_to_int()>4096 or Image.new().load_png_from_buffer(bytes)!=OK: return app.message("Elige un PNG válido de hasta 4096 × 4096")
	var file=app.db.ingest(path,"png")
	if not file: return app.message("No se pudo copiar el PNG")
	var copy=app.db.data.duplicate(true)
	if not copy.menu.has("pictures"): copy.menu.pictures={}
	var key=file.get_basename()
	copy.menu.pictures[key]={"file":file,"local":true,"label":path.get_file(),"sha256":key,"license":"Sin confirmar"}
	copy.menu.items[current].picture=key
	app.commit(copy,"Imagen de interfaz",false)

func update_native(index,value):
	var copy=app.db.data.duplicate(true)
	if not copy.menu.has("race_buttons"): copy.menu.race_buttons={}
	var b=W.race_buttons(copy)[race_selected]
	b[index]=value
	b[1]=clampf(b[1],0,400-b[3])
	b[2]=clampf(b[2],0,720-b[4])
	copy.menu.race_buttons[race_selected]=b
	app.commit(copy,"Botón de inicio · "+race_selected,false)

func native_inspector(p):
	p.section("Menú original de Racing")
	p.text("Selecciona un botón en la vista o en la lista. Su acción se conserva. Los cambios se aplican al juego exportado.")
	var all=W.race_buttons(app.db.data)
	var keys=all.keys()
	if not preload("res://runtime/lan_config.gd").enabled(app.db.data): keys.erase("lan/open")
	if not race_selected in keys: race_selected="new"
	var labels=keys.map(func(k):return all[k][0]+" · "+k)
	UI.choice(p.body,labels,labels[keys.find(race_selected)],func(v):
		race_selected=keys[labels.find(v)]
		p.draw())
	var b=all[race_selected]
	UI.field(p.body,b[0],func(v):update_native(0,v.left(80)))
	for f in [["X",1,0,380],["Y",2,0,680],["Ancho",3,20,400],["Alto",4,24,720]]:
		UI.number(p.body,f[0],b[f[1]],f[2],f[3],1,func(v):update_native(f[1],v))
	UI.check(p.body,"Color de acento",b[5],func(v):update_native(5,v))
	p.button("Restaurar botón",func():
		var copy=app.db.data.duplicate(true)
		if copy.menu.has("race_buttons"): copy.menu.race_buttons.erase(race_selected)
		app.commit(copy,"Restaurar botón",false))
	p.text("Vista de interfaz real sobre fondo neutro. El escenario 3D aparece al probar. Las otras pantallas todavía usan su diseño interno.")
	refresh()

func inspector(p):
	if app.db.data.has("racing"):
		UI.choice(p.body,["Inicio de Racing","Elementos adicionales"],"Inicio de Racing" if native_menu else "Elementos adicionales",func(v):
			native_menu=v=="Inicio de Racing"
			p.draw())
		if native_menu:
			native_inspector(p)
			return
	p.section("Elementos de pantalla")
	var screens=["Inicio","En juego","Pausa","Victoria","Derrota"]
	UI.choice(p.body,screens,screens[W.SCREENS.find(page)],func(v):
		page=W.SCREENS[screens.find(v)]
		p.draw())
	var line=UI.row(p.body)
	var type=UI.choice(line,W.TYPES,"Texto",func(_v):pass)
	UI.action(line,"+ Añadir",func():add_element(W.TYPES[type.selected]),true)
	var names=[]
	var ids=[]
	for i in items().size():
		var e=items()[i]
		if e.screen==page:
			ids.append(i)
			names.append("%d · %s · %s"%[i+1,e.type,e.text.left(20)])
	refresh()
	if not ids: return
	if not current in ids: current=ids[0]
	UI.choice(p.body,names,names[ids.find(current)],func(v):
		current=ids[names.find(v)]
		p.draw())
	var e=items()[current]
	if e.type in ["Texto","Botón","Indicador"]:
		UI.field(p.body,e.text,func(v):update("text",v.left(320)))
		UI.choice(p.body,W.FONTS,e.font,func(v):update("font",v))
		UI.number(p.body,"Letra",e.px,8,120,1,func(v):update("px",v))
	if e.type=="Botón": UI.choice(p.body,W.COMMANDS,e.command,func(v):update("command",v))
	if e.type=="Indicador": UI.choice(p.body,W.METRICS,e.metric,func(v):update("metric",v))
	if e.type in ["Imagen","Fondo"]:
		p.button("Importar PNG",func():app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.png ; Imagen"],import_image))
		if e.picture:
			p.text("Licencia o permiso")
			UI.field(p.body,app.db.data.menu.pictures[e.picture].license,func(v):update("license",v))
	for entry in [["X","x"],["Y","y"],["Ancho","w"],["Alto","h"],["Opacidad","alpha"]]:
		UI.number(p.body,entry[0],e[entry[1]],0,1,.01,func(v):update(entry[1],v))
	for entry in [["Texto","color"],["Fondo","fill"],["Final","end"],["Borde","border"]]:
		var row=UI.row(p.body)
		UI.stretch(UI.label(row,entry[0]))
		var picker=ColorPickerButton.new()
		picker.custom_minimum_size=Vector2(50,26)
		picker.color=Color(e[entry[1]])
		picker.popup_closed.connect(func():update(entry[1],"#"+picker.color.to_html()))
		row.add_child(picker)
	UI.number(p.body,"Grosor",e.stroke,0,15,1,func(v):update("stroke",v))
	for entry in [["Degradado","gradient"],["Sombra","shadow"],["Relieve","raised"]]:
		UI.check(p.body,entry[0],e[entry[1]],func(v):update(entry[1],v))
	p.button("Eliminar elemento",update.bind("remove",0))
