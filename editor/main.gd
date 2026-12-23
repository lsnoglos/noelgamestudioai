extends Control
const UI=preload("res://editor/ui.gd")
const Model=preload("res://runtime/model.gd")
const Library=preload("res://runtime/library.gd")
const Game=preload("res://runtime/game.gd")
const Tile=preload("res://editor/tile.gd")
const Stage=preload("res://editor/stage.gd")
const Inspector=preload("res://editor/panels.gd")
const Services=preload("res://editor/services.gd")
const MenuDesign=preload("res://editor/menu_design.gd")
const NAV=["Proyectos","Mundos","Propiedades","Historia","Misiones","Personajes","Animaciones","Eventos","Menús","Controles","Audio","Recursos 3D","Laboratorio 3D","Asistente IA","Pruebas","Exportar","Configuración"]
const F=preload("res://editor/platforms.gd")
var home
var flat=false
var db=preload("res://editor/storage.gd").new()
var tools=preload("res://ai/tools.gd").new()
var services=Services.new()
var stage
var tabs={}
var panel
var page="Propiedades"
var selected=""
var idx=0
var game=null
var active_view
var frame_play
var dock
var palette
var category="Todo"
var layer_list
var side
var tools_bar
var layer_panel
var filter
var inspector
var level_select
var view_select
var status
var status_bar
var game_stats
var navigation
var console=""
var title
var stop_button
var pause_button
var play_button
var project_buttons=[]
var design
var layout_pad
var play_android=false
var thumbnails={}
var pending_thumbs=[]
var last_save=0
var tableau

func _ready():
	get_tree().auto_accept_quit=false
	theme=UI.theme()
	DisplayServer.window_set_min_size(Vector2i(1000,640))
	if not db.data:
		db.adopt(Model.read("res://examples/Bosque.noel"))
		db.dirty=false
	flat=db.data.mode=="2D"
	idx=clampi(int(db.data.get("area_index",0)),0,db.data.levels.size()-1)
	if flat:
		services.package="org.noel.adventure"
		tools=preload("res://ai/tools2.gd").new()
	if db.data.has("chess"): services.package="org.noel.ajedrez"
	if db.data.has("racing"): services.package="org.noel.racing"
	services.app=self
	add_child(services)
	build_shell()
	restore_view()
	refresh(false)
	message("Arrastra los recursos al escenario   ·   Ctrl+S para guardar   ·   F5 para probar")
	var timer=Timer.new()
	timer.wait_time=45
	timer.timeout.connect(autosave)
	add_child(timer)
	timer.start()
	if db.data.has("tableau"):
		services.package="org.noel.luz"+db.data.id
		tableau=preload("res://editor/tableau_editor.gd").new()
		for child in get_children():
			if child is Control: child.hide()
		add_child(tableau)
		tableau.setup(self)
		return
	get_window().files_dropped.connect(func(files):
		if not game and files.size(): open_external(files[0]))
	if not home and FileAccess.file_exists("user://recovery/last.txt"):
		var path=FileAccess.get_file_as_string("user://recovery/last.txt")
		if FileAccess.file_exists(path): confirm("Hay un autoguardado pendiente. ¿Recuperarlo?",func(): open_project(path,true))

func build_shell():
	var back=ColorRect.new()
	back.color=Color("0f1723")
	back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(back)
	var frame=MarginContainer.new()
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(frame)
	for edge in ["top","left","right","bottom"]: frame.add_theme_constant_override("margin_"+edge,10)
	var shell=UI.column(frame)
	var bar=UI.row(shell)
	UI.label(bar,"  NOEL  ",22,UI.ACCENT)
	if home: project_buttons.append(UI.action(bar,"Inicio",go_home))
	else: UI.label(bar,"GAME STUDIO   /   AI    ",13,UI.DIM)
	for pair in [["Nuevo",new_project],["Abrir",choose_project],["Guardar",save],["Guardar como",save_as],["Deshacer",history.bind(true)],["Rehacer",history.bind(false)]]:
		project_buttons.append(UI.action(bar,pair[0],pair[1]))
	var spacer=Control.new()
	bar.add_child(UI.stretch(spacer))
	play_button=UI.action(bar,"▶   Probar",play,true)
	pause_button=UI.action(bar,"Pausa",pause)
	stop_button=UI.action(bar,"Detener",stop)
	pause_button.disabled=true
	stop_button.disabled=true
	project_buttons.append(UI.action(bar,"Exportar",navigate.bind("Exportar")))
	var split=HSplitContainer.new()
	shell.add_child(UI.stretch(split,true))
	navigation=UI.scroll_panel(split,160)
	navigation.add_theme_constant_override("separation",3)
	UI.section(navigation,"   Espacio de trabajo")
	var nav=NAV.duplicate()
	if not flat:
		nav.insert(2,"Cápsulas")
		nav.insert(3,"Gráficos")
		nav.insert(4,"Modelos 3D")
		nav.insert(5,"Multijugador")
	if flat:
		for k in ["Animaciones","Recursos 3D","Laboratorio 3D"]: nav.erase(k)
		nav.insert(2,"Capas")
	for k in nav:
		var b=UI.action(navigation,"  "+k,navigate.bind(k))
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		tabs[k]=b
	var main=HSplitContainer.new()
	split.add_child(UI.stretch(main,true))
	main.split_offset=670
	var work=VSplitContainer.new()
	main.add_child(UI.stretch(work,true))
	var center=UI.column(work)
	UI.stretch(center,true)
	var row=UI.row(center)
	level_select=OptionButton.new()
	level_select.custom_minimum_size.x=131
	level_select.fit_to_longest_item=false
	level_select.clip_text=true
	level_select.item_selected.connect(switch_level)
	row.add_child(level_select)
	if flat:
		tools_bar=UI.row(center)
		var selection=ButtonGroup.new()
		for tool in ["Seleccionar","Pincel","Rectángulo","Rellenar","Borrar"]:
			var b=UI.action(tools_bar,tool,func():
				stage.set_tool(tool)
				if tool!="Seleccionar": message("Elige un recurso para pintar o arrastra sobre el mapa"))
			b.toggle_mode=true
			b.button_group=selection
			b.button_pressed=tool=="Seleccionar"
		UI.action(row,"Ajustar",func(): stage.fit_all())
		var guide=UI.action(row,"Cuadrícula",func():
			stage.grid=not stage.grid
			stage.queue_redraw())
		guide.toggle_mode=true
		guide.button_pressed=true
	else:
		var views=["3D","2D","Cenital","Frente","Lado"]
		if db.data.has("racing"): views.append("Recorrido")
		view_select=UI.choice(row,views,"3D",show_stage_view)
	if not flat:
		var hand=UI.action(row,"Mano",func(): stage.hand=not stage.hand)
		hand.toggle_mode=true
		hand.tooltip_text="Arrastra con el botón izquierdo para navegar; clic en la vista y WASD o flechas"
		UI.action(row,"Ver área",func(): stage.fit_world()).tooltip_text="Encuadrar toda el área sin cambiar la selección"
	UI.action(row,"Centrar",center_on).tooltip_text="Encuadrar selección"
	UI.action(row,"Duplicar",duplicate_selected)
	UI.action(row,"Eliminar",delete_selected)
	UI.action(row,"Paneles",func():
		dock.visible=not dock.visible
		navigation.get_parent().get_parent().visible=dock.visible
		side.visible=dock.visible)
	stage=preload("res://editor/canvas2.gd").new() if flat else Stage.new()
	stage.studio=self
	stage.custom_minimum_size=Vector2(370,245)
	center.add_child(UI.stretch(stage,true))
	design=MenuDesign.new()
	design.app=self
	center.add_child(UI.stretch(design,true))
	design.hide()
	layout_pad=preload("res://editor/layout.gd").new()
	layout_pad.app=self
	center.add_child(UI.stretch(layout_pad,true))
	layout_pad.hide()
	active_view=SubViewportContainer.new()
	active_view.stretch=true
	active_view.custom_minimum_size=Vector2(360,235)
	if db.data.has("racing"):
		frame_play=AspectRatioContainer.new()
		frame_play.ratio=9.0/16.0
		center.add_child(UI.stretch(frame_play,true))
		frame_play.add_child(active_view)
		active_view.custom_minimum_size=Vector2(135,240)
	else:
		center.add_child(UI.stretch(active_view,true))
		frame_play=active_view
	frame_play.hide()
	dock=PanelContainer.new()
	dock.custom_minimum_size.y=153
	work.add_child(dock)
	var lib=UI.column(dock)
	UI.stretch(lib,true)
	var head=UI.row(lib)
	UI.section(head,"Biblioteca")
	if flat:
		UI.choice(head,["Todo","Fondos","Decoración","Terrenos","Personajes","Objetos","Locales"],category,func(v):
			category=v
			fill_palette(filter.text))
	filter=LineEdit.new()
	filter.placeholder_text="Buscar · árbol, house, enemy…"
	filter.text_changed.connect(fill_palette)
	head.add_child(UI.stretch(filter))
	if flat:
		filter.placeholder_text="Buscar · enemigo, moneda, portal…"
		UI.action(head,"+ PNG",characters)
		UI.action(head,"+ Cielos",func():
			var copy=db.data.duplicate(true)
			copy.assets.merge(Model.read("res://assets/skies.json"))
			commit(copy,"Cielos y vegetación disponibles")).tooltip_text="Añadir recursos a proyectos anteriores"
		UI.action(head,"Aplicar fondo",apply_background).tooltip_text="Selecciona un fondo en la biblioteca y ajústalo al área"
	else: UI.action(head,"+ Importar GLB",import_dialog)
	var scroll=ScrollContainer.new()
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	lib.add_child(UI.stretch(scroll,true))
	scroll.custom_minimum_size.y=91
	palette=UI.row(scroll)
	if flat:
		side=VSplitContainer.new()
		side.custom_minimum_size.x=292
		main.add_child(side)
		inspector=UI.scroll_panel(side,292)
		inspector.get_parent().get_parent().size_flags_vertical=SIZE_EXPAND_FILL
		layer_panel=PanelContainer.new()
		layer_panel.custom_minimum_size.y=257
		side.add_child(layer_panel)
		var stack=UI.column(layer_panel)
		var modes=UI.row(stack)
		UI.section(modes,"Capas")
		UI.choice(modes,["Normal","Enfoque","Aislamiento"],stage.mode,func(v):
			stage.mode=v
			stage.queue_redraw())
		UI.action(modes,"Auto",func():
			stage.manual_layer=false
			message("Destino automático según el recurso")).tooltip_text="Elegir capa automáticamente al colocar"
		layer_list=preload("res://editor/layer_list.gd").new()
		stack.add_child(layer_list)
		layer_list.setup(self)
		for group in [[["Nueva","add","Crear una capa"],["Duplicar","duplicate","Duplicar la capa seleccionada con sus objetos"],["Visible","visible","Mostrar u ocultar la capa seleccionada"]],[["Bloquear","locked","Bloquear o desbloquear la capa seleccionada"],["Grupo…","group","Asignar un grupo a la capa seleccionada; otras capas con ese nombre se controlan juntas"],["Eliminar","remove","Eliminar la capa seleccionada y sus objetos"]]]:
			var actions=UI.row(stack)
			actions.add_theme_constant_override("separation",3)
			for item in group:
				var b=UI.stretch(UI.action(actions,item[0],layer_action.bind(item[1])))
				b.add_theme_font_size_override("font_size",12)
				b.tooltip_text=item[2]
	else:
		inspector=UI.scroll_panel(main,292)
		side=inspector.get_parent().get_parent()
	panel=Inspector.new()
	panel.app=self
	panel.body=inspector
	status_bar=UI.row(shell)
	title=UI.label(status_bar,"",13,UI.ACCENT)
	status=UI.stretch(UI.label(status_bar,"",13,UI.DIM))
	status.clip_text=true
	game_stats=UI.label(status_bar,"",12,UI.DIM)
	navigate("Propiedades")

func layer_action(action):
	if game: return
	var l=area().layers[stage.active_layer]
	if action=="group":
		var dlg=ConfirmationDialog.new()
		dlg.title="Grupo de la capa · "+l.name
		dlg.ok_button_text="Guardar grupo"
		dlg.cancel_button_text="Cancelar"
		var root=UI.column(dlg)
		root.custom_minimum_size.x=365
		UI.label(root,"Escribe el mismo nombre en las capas que quieras ocultar o bloquear juntas. Deja vacío para separar. Para agrupar objetos, selecciona varios y usa Ctrl+G.",14,UI.DIM,true)
		var name_field=LineEdit.new()
		name_field.text=l.get("group","")
		name_field.placeholder_text="Nombre del grupo"
		root.add_child(name_field)
		var original_revision=db.revision
		var original_idx=idx
		var original_layer=stage.active_layer
		dlg.confirmed.connect(func():
			if db.revision!=original_revision or idx!=original_idx: return message("La escena cambió. Abre el grupo de nuevo.")
			stage.active_layer=original_layer
			panel.options2.change("group",name_field.text.strip_edges().left(40)))
		dlg.visibility_changed.connect(func():
			if not dlg.visible: dlg.queue_free())
		add_child(dlg)
		dlg.popup_centered()
		return
	if action=="remove": return confirm("¿Eliminar la capa y sus objetos?",panel.options2.change.bind(action,0))
	panel.options2.change(action,not l.get(action,false))

func apply_background():
	if game or not stage.brush or db.data.assets[stage.brush].role!="adorno": return message("Elige un fondo o adorno de la biblioteca")
	var copy=db.data.duplicate(true)
	var a=copy.levels[idx]
	var i=stage.target_layer(stage.brush)
	if not stage.writable(i): return message("Desbloquea la capa de destino y hazla visible")
	a.objects=a.objects.filter(func(o):return not (o.layer==a.layers[i].id and o.get("backdrop",false) and not o.locked))
	var o=F.add(copy,idx,stage.brush,a.width*.5,a.height*.5,a.width,a.height)
	o.layer=a.layers[i].id
	o.backdrop=true
	stage.pending=""
	stage.active_layer=i
	commit(copy,"Fondo ajustado al escenario")

func fill_palette(search=""):
	UI.clear(palette)
	var keys=db.data.assets.keys()
	keys.sort_custom(func(a,b): return db.data.assets[a].role<db.data.assets[b].role)
	for k in keys:
		var entry=db.data.assets[k]
		if flat and category!="Todo":
			var cat="Objetos"
			if entry.role=="adorno": cat="Fondos" if entry.layer<2 else "Decoración"
			if entry.role in F.V.SOLID: cat="Terrenos"
			if entry.role in F.V.ENEMIES or entry.role=="jugador": cat="Personajes"
			if category=="Locales":
				if not entry.get("local",false): continue
			elif category!=cat: continue
		if search and not search.to_lower() in (entry.label+" "+entry.role+" "+entry.get("tags","")+" "+k).to_lower(): continue
		var tile=Tile.new()
		tile.resource_key=k
		tile.text=entry.label
		tile.custom_minimum_size=Vector2(108,72)
		tile.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tile.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
		tile.add_theme_font_size_override("font_size",12)
		tile.tooltip_text=entry.role+" · "+entry.get("license","")+("\nArrastra o pulsa y elige una posición" if flat else "\nArrastra al mundo o pulsa para colocar en el centro")
		tile.pressed.connect(func():
			if flat:
				if stage.tool in ["Seleccionar","Borrar"]:
					stage.set_tool("Seleccionar")
					stage.pending=k
				stage.brush=k
				stage.queue_redraw()
				message("Coloca "+entry.label+" · clic derecho para cancelar")
			else: place(k,stage.focus))
		palette.add_child(tile)
		if flat:
			tile.icon=stage.art.icon(entry)
			tile.expand_icon=true
			tile.add_theme_constant_override("icon_max_width",46)
		elif thumbnails.has(k): tile.icon=thumbnails[k]
		elif not pending_thumbs.has(k): pending_thumbs.append(k)

func _process(_dt):
	game_stats.text="%d FPS   ·   %d objetos   ·   %d MB "%[Engine.get_frames_per_second(),area().objects.size(),OS.get_static_memory_usage()/1048576]
	if game and db.data.has("racing") and page=="Pruebas" and is_instance_valid(panel.stats):
		var v=game.drive
		panel.stats.text="%s · %d km/h · %d m · %d vidas\n%s"%[game.mode,v.speed*3.6,v.distance,v.lives,", ".join(game.trace.slice(-5))]
	if game and not db.data.has("chess") and game.hero and page=="Pruebas" and is_instance_valid(panel.stats):
		var states=game.enemies.map(func(f):return f.state)
		panel.stats.text="%s\n%s\nSalud %d · Vidas %d\n%s\n%s"%[game.mode,game.hero.position.snapped(Vector2.ONE*.1) if flat else game.hero.position.snapped(Vector3.ONE*.1),game.health,game.lives,", ".join(states),", ".join(game.trace.slice(-5))]
	if pending_thumbs and Engine.get_process_frames()%3==0 and DisplayServer.get_name()!="headless":
		var k=pending_thumbs.pop_front()
		if db.data.assets.has(k): thumbnail(k)

func thumbnail(key):
	var entry=db.data.assets[key]
	var node=stage.cache.fetch(entry,db.root)
	if not node: return
	var vp=SubViewport.new()
	vp.size=Vector2i(96,54)
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(vp)
	vp.add_child(node)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-45,20,0)
	light.light_energy=.57
	vp.add_child(light)
	var camera=Camera3D.new()
	vp.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var bounds=AABB()
	for m in node.find_children("*","MeshInstance3D",true,false):
		var b=m.global_transform*m.get_aabb()
		bounds=b if not bounds.has_volume() else bounds.merge(b)
	camera.size=maxf(1.4,maxf(bounds.size.y*1.18,bounds.size.length()*.72))
	camera.position=bounds.get_center()+Vector3(.6,.42,1)*camera.size*2
	camera.look_at(bounds.get_center())
	Library.animate(node,{"animations":Model.ANIMS},"idle")
	await RenderingServer.frame_post_draw
	var picture=vp.get_texture().get_image()
	if picture:
		picture.resize(76,42,Image.INTERPOLATE_LANCZOS)
		thumbnails[key]=ImageTexture.create_from_image(picture)
		for tile in palette.get_children():
			if tile.resource_key==key: tile.icon=thumbnails[key]
	vp.queue_free()

func area(): return db.data.levels[idx]
func obj(): return Model.locate(area(),selected)

func show_stage_view(v):
	if flat or game: return
	design.hide()
	layout_pad.hide()
	stage.show()
	stage.set_view(v)
	if view_select:
		for i in view_select.item_count:
			if view_select.get_item_text(i)==v:
				view_select.select(i)
				break

func navigate(k):
	page=k
	inspector.get_parent().scroll_vertical=0
	for key in tabs:
		tabs[key].add_theme_stylebox_override("normal",UI.box("25483f" if key==k else "18222f",6,7))
		tabs[key].add_theme_color_override("font_color",UI.ACCENT if key==k else UI.DIM)
	if not game:
		design.visible=k=="Menús"
		layout_pad.visible=k=="Controles"
		layout_pad.refresh()
		stage.visible=not design.visible and not layout_pad.visible
	panel.draw()
	design.queue_redraw()

func select(id):
	selected=id
	stage.redraw()
	if layer_list: layer_list.refresh()
	if page not in ["Personajes","Animaciones","Propiedades"]: navigate("Propiedades")
	else: panel.draw()

func switch_level(i):
	if game: return
	idx=i
	if flat:
		stage.set_tool("Seleccionar")
		stage.manual_layer=false
		stage.brush=""
		stage.many=[]
		stage.fit=true
		stage.auto_fit()
	selected=""
	refresh()
	if not flat:
		stage.route_at=0
		stage.fit_world()

func center_on():
	var o=obj()
	if flat:
		stage.fit=not o
		if o: stage.focus=Vector2(o.x,o.y)
		else: stage.auto_fit()
		stage.queue_redraw()
		return
	if stage.mode=="Recorrido": show_stage_view("3D")
	if o: stage.frame_object(o.id)
	else: stage.fit_world()

func refresh(rebuild=true):
	idx=clampi(idx,0,db.data.levels.size()-1)
	if not obj(): selected=""
	title.text=("●  " if db.dirty else "")+db.data.name+"    /    "+area().name+"   "
	level_select.clear()
	for a in db.data.levels: level_select.add_item(a.name)
	level_select.select(idx)
	if rebuild: stage.refresh()
	if layer_list: layer_list.refresh()
	fill_palette(filter.text)
	layout_pad.refresh()
	panel.draw()
	design.queue_redraw()

func commit(d,note,rebuild=true):
	preload("res://runtime/quality.gd").prune(d)
	if game:
		message("Detén la partida antes de editar")
		return
	if not db.apply(d,note):
		message(db.error)
		return
	message(note)
	refresh(rebuild)

func history(back):
	if game: return
	db.travel(back)
	refresh()

func move_to(id,p):
	var d=tools.plan(db.data,idx,{"ops":[{"tool":"objects.move","id":id,"x":p.x,"z":p.y}]})
	if d: commit(d,"Posición actualizada")
	else: message(tools.error)

func place(k,p):
	if game: return
	if flat:
		if not stage.inside(p): return message("Coloca el objeto dentro del área")
		var i=stage.target_layer(k)
		if not stage.writable(i): return message("Capa oculta o bloqueada")
		p=stage.placement(k,p)
		var copy=db.data.duplicate(true)
		var made=F.add(copy,idx,k,p.x,p.y)
		made.layer=area().layers[i].id
		var reason=Model.check(copy)
		if reason: return message(reason)
		stage.active_layer=i
		selected=made.id
		stage.many=[selected]
		commit(copy,"Objeto 2D añadido")
		navigate("Propiedades")
		return
	p=stage.quantize(p)
	var d=tools.plan(db.data,idx,{"ops":[{"tool":"objects.create","asset":k,"x":p.x,"z":p.y}]})
	if not d: return message(tools.error)
	selected=d.levels[idx].objects.back().id
	commit(d,"Recurso colocado")
	navigate("Propiedades")

func duplicate_selected():
	if flat: return stage.batch("copy")
	if not obj(): return message("Selecciona una instancia")
	var copy=obj().duplicate(true)
	copy.id=Model.uid()
	copy.x+=2
	copy.label+=" 2"
	var d=db.data.duplicate(true)
	d.levels[idx].objects.append(copy)
	selected=copy.id
	commit(d,"Instancia duplicada")

func delete_selected():
	if not obj() or obj().locked: return message("Selecciona una instancia sin bloqueo")
	if flat: return confirm("¿Eliminar la selección?",stage.batch.bind("delete"))
	var id=selected
	confirm("¿Eliminar "+obj().label+"?",func():
		var d=tools.plan(db.data,idx,{"ops":[{"tool":"objects.delete","id":id}]})
		if d: commit(d,"Instancia eliminada"))

func confirm(txt,fn):
	var dlg=ConfirmationDialog.new()
	dlg.title="Noel Game Studio AI"
	dlg.dialog_text=txt
	dlg.ok_button_text="Aceptar"
	dlg.cancel_button_text="Cancelar"
	dlg.confirmed.connect(fn)
	dlg.visibility_changed.connect(func():
		if not dlg.visible: dlg.queue_free())
	add_child(dlg)
	dlg.popup_centered()

func choose(mode,filters,fn):
	var dlg=FileDialog.new()
	dlg.access=FileDialog.ACCESS_FILESYSTEM
	dlg.file_mode=mode
	dlg.filters=PackedStringArray(filters)
	dlg.use_native_dialog=true
	dlg.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if mode==FileDialog.FILE_MODE_SAVE_FILE: dlg.current_file=db.data.name.validate_filename()+".nls"
	dlg.file_selected.connect(fn)
	dlg.dir_selected.connect(fn)
	dlg.canceled.connect(dlg.queue_free)
	dlg.file_selected.connect(func(_v): dlg.queue_free())
	dlg.dir_selected.connect(func(_v): dlg.queue_free())
	add_child(dlg)
	dlg.popup_centered_ratio(.77)

func guard(fn):
	if db.dirty: confirm("Hay cambios sin guardar. ¿Descartarlos?",fn)
	else: fn.call()

func new_project():
	guard(func():
		clear_recovery()
		if home:
			home.start(F.create("Mi juego 2D") if flat else Model.create("Mi juego"),"Proyectos")
			return
		db.adopt(F.create("Mi juego 2D") if flat else Model.create("Mi juego"))
		switch_level(0)
		navigate("Proyectos")
		message("Coloca un jugador y una salida desde la biblioteca"))

func choose_project():
	choose(FileDialog.FILE_MODE_OPEN_FILE,["*.nls,*.noel,*.bak,*.auto ; Proyectos y copias"],open_project)

func open_external(path):
	if flat and path.get_extension().to_lower() in ["png","jpg","webp","jpeg"]: characters(path)
	elif not flat and path.get_extension().to_lower() in ["glb","gltf"]: services.import_glb(path)
	elif path.get_extension().to_lower() in ["noel","nls"]: open_project(path)
	else: message("Arrastra un recurso compatible o un proyecto NLS")

func open_project(path,recover=false):
	guard(func():
		if home: return home.open(path)
		if not db.open(path): return message(db.error)
		if not recover: clear_recovery()
		if recover or path.begins_with("res://") or not path.ends_with(".nls"):
			db.path=""
			db.dirty=true
		switch_level(0)
		message("Proyecto abierto"))

func save():
	if not db.path: return save_as()
	write_project(db.path)

func save_as():
	choose(FileDialog.FILE_MODE_SAVE_FILE,["*.nls ; Noel Game Studio Project"],write_project)

func record_view():
	db.data.area_index=idx
	var view={"x":stage.focus.x,"y":stage.focus.y,"zoom":stage.zoom}
	if not flat:
		view.distance=stage.distance
		view.pitch=stage.pitch
		view.yaw=stage.yaw
	db.data.editor_view=view

func restore_view():
	var view=db.data.get("editor_view",{})
	if not view is Dictionary or not view.has_all(["x","y","zoom"]): return
	for value in view.values():
		if not Model.number(value) or absf(value)>1e6: return
	stage.focus=Vector2(view.x,view.y)
	stage.zoom=clampf(view.zoom,.001,5) if flat else clampf(view.zoom,1,120)
	if flat: stage.fit=false
	else:
		stage.distance=clampf(view.get("distance",53),1,500)
		stage.pitch=clampf(view.get("pitch",.72),.01,1.569)
		stage.yaw=view.get("yaw",-.42)
		stage.align_camera()

func write_project(path):
	if not path.ends_with(".nls"): path+=".nls"
	record_view()
	if stage.visible and not game and DisplayServer.get_name()!="headless":
		var img=get_viewport().get_texture().get_image()
		if img:
			var preview=img.get_region(Rect2i(stage.get_global_rect()))
			preview.resize(288,162,Image.INTERPOLATE_BILINEAR)
			preview.save_png("user://preview-"+db.data.id+".png")
	if db.save(path):
		clear_recovery()
		refresh(false)
		message("Guardado · "+path)
	else: message(db.error)

func autosave():
	if not db.dirty or game or last_save==db.revision: return
	record_view()
	var path=db.recover_path()
	if db.save(path,true):
		last_save=db.revision
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://recovery"))
		var f=FileAccess.open("user://recovery/last.txt",FileAccess.WRITE)
		if f: f.store_string(path)
		message("Copia de recuperación actualizada")
	else: message(db.error)

func clear_recovery():
	var index="user://recovery/last.txt"
	if FileAccess.file_exists(index) and ProjectSettings.globalize_path(FileAccess.get_file_as_string(index))==db.recover_path():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(index))

func import_dialog():
	choose(FileDialog.FILE_MODE_OPEN_FILE,["*.glb,*.gltf ; GLB y glTF 2.0"],services.import_glb)

func preview_route():
	if game or not db.data.has("racing"): return
	var at=clampf(stage.route_at,0,maxf(0,area().course.length-1))
	play()
	if not game: return
	# Independent inspection, not a saved race or a modification of the project.
	game.drive.path=""
	game.load_area(idx)
	game.drive.start(game.data.levels[idx],idx,0,false)
	game.drive.distance=at
	game.drive.immune=0
	if not is_instance_valid(game.motor): game.motor=game.audio.play("motor")
	game.set_mode("play")
	game.road.frame(0,"play")
	message("Vista de prueba desde %d m · sesión sin guardar"%roundi(at))

func play(at=null):
	if game: return
	var reason=Model.check(db.data,true)
	if reason: return message(reason)
	for a in db.data.levels:
		for o in a.objects:
			if not FileAccess.file_exists(Library.resolve(db.data.assets[o.asset],db.root)): return message("Falta "+o.asset)
	if flat and stage.art.error: return message(stage.art.error)
	if not flat and stage.world.missing: return message("Corrige los recursos que faltan")
	services.listen("")
	var view=SubViewport.new()
	view.own_world_3d=true
	active_view.add_child(view)
	if db.data.has("chess"):
		game=preload("res://runtime/chess.gd").new()
	elif db.data.has("racing"):
		game=preload("res://runtime/race.gd").new()
		game.preview=true
		game.leave_editor.connect(stop,CONNECT_DEFERRED)
	else: game=preload("res://runtime/game2.gd").new() if flat else Game.new()
	view.add_child(game)
	stage.hide()
	design.hide()
	layout_pad.hide()
	frame_play.show()
	if flat:
		layer_panel.hide()
		tools_bar.hide()
	dock.hide()
	level_select.disabled=true
	for b in project_buttons+[play_button]: b.disabled=true
	stop_button.disabled=false
	pause_button.disabled=false
	var simulation=db.data
	if flat and at is Vector2:
		simulation=db.data.duplicate(true)
		for obj2 in simulation.levels[idx].objects:
			if obj2.role=="jugador" and not obj2.hidden:
				obj2.x=clampf(at.x,0,area().width)
				obj2.y=clampf(at.y,0,area().height)
	game.setup(simulation,db.root,idx,play_android)
	navigate("Pruebas")
	if db.data.has("chess"): return message("Selecciona una pieza y su destino.")
	if db.data.has("racing"): return message("A/D girar · W acelerar · S frenar · Espacio saltar · Esc pausa")
	message("A / D · Mayús correr · Espacio saltar · F pulso · I bolsa · Esc pausa" if flat else "WASD · Mayús correr · Espacio saltar · F o clic pulso · Botón derecho cámara · Esc pausa")

func pause():
	if game: game.command("pause")

func stop():
	if not game: return
	var view=game.get_parent()
	game=null
	active_view.remove_child(view)
	view.queue_free()
	frame_play.hide()
	if flat:
		layer_panel.show()
		tools_bar.show()
	stage.show()
	dock.show()
	level_select.disabled=false
	for b in project_buttons+[play_button]: b.disabled=false
	stop_button.disabled=true
	pause_button.disabled=true
	navigate("Propiedades")
	message("Prueba finalizada · el proyecto conserva su estado")

func message(s):
	if tableau: tableau.notify_text(s)
	console=(console+"\n"+s).right(2200)
	if status:
		status.text=s
		status.tooltip_text=s

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		guard(func():
			clear_recovery()
			get_tree().quit())

func _unhandled_key_input(e):
	if tableau: return tableau.shortcut(e)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F5:
			if game: stop()
			else: play()
		if game: return
		if e.ctrl_pressed:
			match e.keycode:
				KEY_S: save()
				KEY_Z: history(true)
				KEY_Y: history(false)
				KEY_D: duplicate_selected()
				KEY_C:
					if flat: stage.copy_objects()
				KEY_V:
					if flat: stage.paste_objects()
				KEY_G:
					if flat: stage.group_selection(not e.shift_pressed)
		elif e.keycode==KEY_DELETE: delete_selected()

func go_home():
	if services.worker or services.pid>0 or services.ai.pid>0 or services.target: return message("Termina o cancela la operación antes de volver")
	guard(func():
		clear_recovery()
		home.landing())

func characters(path=""):
	if game: return
	var win=load("res://editor/character2.gd").new()
	win.app=self
	add_child(win)
	win.popup_centered(Vector2i(920,605))
	if path: win.import_image(path)
