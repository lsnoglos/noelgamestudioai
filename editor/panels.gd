extends RefCounted
var model_studio=preload("res://editor/model_studio.gd").new()
const UI=preload("res://editor/ui.gd")
const Model=preload("res://runtime/model.gd")
const Library=preload("res://runtime/library.gd")
const Build=preload("res://exporters/build.gd")
var graphics_panel=preload("res://editor/graphics.gd").new()
var capsules=preload("res://editor/capsule_panel.gd").new()
var story=preload("res://editor/story.gd").new()
var event_editor=preload("res://editor/events.gd").new()
var options2=preload("res://editor/options2.gd").new()
var app
var body
var stats
var difficulty=1
var audio_key="ambiente"
var asset_key=""
var provider_search=""
var s
var d
var a
var o
var bindings={"speed":"Velocidad","hp":"Salud","range":"Detección","patrol":"Patrulla","interval":"Intervalo","reach":"Alcance","damage":"Daño","run":"Carrera","jump":"Salto","power":"Potencia","required":"Sellos requeridos","lives":"Vidas","health":"Salud inicial","points":"Puntos ×","cooldown":"Espera ×"}

func text(t): return UI.label(body,t,14,UI.DIM,true)
func section(t): return UI.section(body,t)
func button(t,fn,main=false): return UI.action(body,t,fn,main)

func update(scope,key,value):
	var copy=d.duplicate(true)
	var area=copy.levels[app.idx]
	var obj=Model.locate(area,app.selected)
	var field
	match scope:
		"area": field=area
		"course": field=area.course
		"vehicle": field=preload("res://runtime/drive.gd").player(area)
		"drivetrain": field=preload("res://runtime/drive.gd").player(area).components
		"object": field=obj
		"components": field=obj.components
		"animations": field=obj.animations
		"project": field=copy
		"asset": field=copy.assets[asset_key]
		"difficulty": field=copy.difficulties[difficulty]
		"sound": field=copy.audio[audio_key]
		_: field=copy[scope]
	field[key]=value
	app.commit(copy,"Actualizado · "+key,scope in ["object","area","graphics","animations","components"])

func number(title,scope,key,v,lo,hi,step=.1):
	return UI.number(body,title,v,lo,hi,step,func(x): update(scope,key,x))

func line(title,scope,key,v):
	text(title)
	return UI.field(body,v,func(x): update(scope,key,x))

func color_field(title,scope,key,v):
	var row=UI.row(body)
	UI.stretch(UI.label(row,title))
	var b=ColorPickerButton.new()
	b.custom_minimum_size=Vector2(60,30)
	b.color=Color.from_string(v,Color.WHITE)
	b.edit_alpha=false
	b.popup_closed.connect(func(): update(scope,key,"#"+b.color.to_html(false)))
	row.add_child(b)

func draw():
	s=app.services
	d=app.db.data
	a=app.area()
	o=app.obj()
	UI.clear(body)
	UI.label(body,app.page,21)
	if app.game and app.page!="Pruebas":
		text("Partida en curso")
		button("Detener para editar",app.stop)
		return
	if d.has("chess") and app.page in ["Propiedades","Mundos","Personajes"]:
		section("Ajedrez LR")
		var colors=["Blanco y negro","Café y blanco","Verde y blanco"]
		UI.choice(body,colors,colors[int(d.chess.palette)],func(v):
			var copy=d.duplicate(true)
			copy.chess.palette=colors.find(v)
			app.commit(copy,"Color del tablero"))
		UI.check(body,"Contra computadora",d.chess.cpu,func(v):
			var copy=d.duplicate(true)
			copy.chess.cpu=v
			app.commit(copy,"Rival"))
		UI.number(body,"Nivel",d.chess.level+1,1,11,1,func(v):
			var copy=d.duplicate(true)
			copy.chess.level=int(v)-1
			app.commit(copy,"Nivel"))
		button("Jugar partida",app.play,true)
		text("F5 abre el tablero. Guarda el proyecto para conservar estas opciones.")
		return
	if d.has("racing") and app.page in ["Personajes","Animaciones"]:
		racing_actors()
		return
	if app.page=="Personajes":
		var active=preload("res://editor/roster.gd").draw(self)
		if not active and not app.flat: return
	if app.page=="Mundos" and not story.areas(self): return
	if app.flat and app.page in ["Mundos","Capas","Propiedades","Personajes"]:
		options2.draw(self)
		return
	match app.page:
		"Proyectos":
			line("Nombre","project","name",d.name)
			line("Autor","project","author",d.get("author",""))
			line("Descripción","project","description",d.description)
			line("Género","project","genre",d.genre)
			line("Estilo","project","style",d.style)
			button("Duplicar como…",app.save_as)
			button("Abrir Bosque abandonado",app.open_project.bind("res://examples/Bosque.noel"))
			if app.db.path:
				text(app.db.path)
				if FileAccess.file_exists(app.db.path+".bak"): button("Abrir respaldo anterior",app.open_project.bind(app.db.path+".bak",true))
			section("Cambios recientes")
			for h in d.history.slice(-6): text(h.change)
		"Gráficos": graphics_panel.draw(self)
		"Modelos 3D":
			button("Noel Asset Studio",open_asset_studio,true)
			model_studio.draw(self)
		"Cápsulas": capsules.draw(self)
		"Multijugador": preload("res://editor/lan_panel.gd").draw(self)
		"Mundos": world_options()
		"Propiedades","Personajes","Animaciones": objects()
		"Historia","Misiones":
			if d.has("racing") and app.page=="Misiones":
				text("Objetivos opcionales del modo individual. Se evalúan al avanzar en la historia. Ejemplos: dinero ≥ 500, distancia ≥ 2000, vidas ≥ 1.")
				if not d.get("sequence",[]): text("Este proyecto aún no tiene una ruta de misiones personalizada.")
			story.draw(self)
		"Eventos":
			if d.has("racing"): racing_events()
			rules()
		"Menús":
			app.design.inspector(self)
			for k in ["play","win","lose"]: line({"play":"Botón de inicio","win":"Victoria","lose":"Derrota"}[k],"menu",k,d.menu[k])
			color_field("Acento","menu","accent",d.menu.accent)
			section("Dificultad")
			var labels=d.difficulties.map(func(diff):return diff.name)
			difficulty=mini(difficulty,labels.size()-1)
			UI.choice(body,labels,labels[difficulty],func(v):
				difficulty=labels.find(v)
				draw())
			for k in d.difficulties[difficulty]:
				if k!="name": number(bindings.get(k,k),"difficulty",k,d.difficulties[difficulty][k],.1 if k not in ["lives","health"] else 1,999,1 if k in ["lives","health"] else .1)
			button("+ Duplicar dificultad",func():
				var copy=d.duplicate(true)
				var diff=copy.difficulties[difficulty].duplicate()
				diff.name="Nivel "+str(copy.difficulties.size()+1)
				copy.difficulties.append(diff)
				app.commit(copy,"Dificultad añadida",false))
		"Controles":
			section("Cámara · posición en pantalla")
			var cy=.65 if d.has("racing") else (.57 if app.flat else .5)
			number("Horizontal","touch","camera_x",d.touch.get("camera_x",.39 if app.flat else .5),.15,.85,.01)
			number("Vertical","touch","camera_y",d.touch.get("camera_y",cy),.15,.85,.01)
			button("Centrar y proteger",func():
				var copy=d.duplicate(true)
				copy.touch.camera_x=.5
				copy.touch.camera_y=cy
				app.commit(copy,"Cámara centrada",false))
			text("Usa el centro para dejar libres las esquinas de los controles.")
			section("Teclado")
			for k in d.keys:
				var row=UI.row(body)
				UI.stretch(UI.label(row,k))
				var keys=["W","A","S","D","I","F","E","X","C","Z","Q","P","R","Space","Shift","Escape","Up","Down","Left","Right","Enter","Ctrl"]
				UI.choice(row,keys,d.keys[k],func(v): update("keys",k,v))
			section("Inclinación y respaldo táctil")
			UI.check(body,"Acelerómetro",d.touch.get("tilt",false),func(v):update("touch","tilt",v))
			number("Sensibilidad","touch","tilt_gain",d.touch.get("tilt_gain",2),.2,4,.1)
			number("Zona muerta","touch","tilt_dead",d.touch.get("tilt_dead",.1),0,.5,.01)
			number("Centro neutro","touch","tilt_zero",d.touch.get("tilt_zero",0),-1,1,.01)
			if d.has("racing"): text("El jugador puede recalibrar el teléfono en Controles.")
			section("Táctil")
			number("Tamaño","touch","size",d.touch["size"],.6,1.7)
			number("Opacidad","touch","opacity",d.touch.opacity,.2,1)
			number("Zona muerta","touch","deadzone",d.touch.deadzone,.01,.55,.01)
			number("Sensibilidad","touch","sensitivity",d.touch.sensitivity,.001,.012,.001)
			UI.check(body,"Para zurdos",d.touch.left,func(v):update("touch","left",v))
			button("Restaurar posiciones",update.bind("touch","positions",{}))
		"Audio": audio_page()
		"Recursos 3D": resources()
		"Laboratorio 3D":
			button("Noel Asset Studio",open_asset_studio,true)
			text("TripoSR · una imagen centrada, preferiblemente con fondo transparente. Las zonas ocultas son estimaciones.")
			if not FileAccess.file_exists(s.python) or not FileAccess.file_exists(s.lab_script):
				button("Instalar laboratorio TripoSR",func():app.confirm("Descargar Python, PyTorch, TripoSR y pesos localmente. Requiere varios GB. ¿Continuar?",s.install.bind("TripoSR")),true)
			text("Al terminar, el GLB se incorpora a Recursos 3D. Revisa la licencia y arrástralo al escenario. No crea automáticamente un esqueleto animado.")
			UI.number(body,"Resolución",s.lab_resolution,48,256,16,func(v):s.lab_resolution=int(v))
			button("Reconstruir imagen",func(): app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.png,*.jpg,*.jpeg,*.webp ; Fotografía"],s.reconstruct),true)
			if FileAccess.file_exists(s.lab_output): button("Guardar GLB…",func():app.choose(FileDialog.FILE_MODE_SAVE_FILE,["*.glb ; Modelo"],func(path):DirAccess.copy_absolute(s.lab_output,path)))
			button("Cancelar",s.cancel)
			button("Ver dependencias",app.navigate.bind("Configuración"))
			feedback()
		"Asistente IA": agent()
		"Pruebas":
			if not app.game:
				UI.check(body,"Mostrar controles táctiles",app.play_android,func(v):app.play_android=v)
				button("Desde el área actual",app.play,true)
				if app.flat: button("Desde el centro de la vista",app.play.bind(app.stage.focus))
				button("Desde el inicio",func():
					app.switch_level(0)
					app.play())
				var problem=Model.check(d,true)
				text(problem if problem else "Estructura válida")
			else:
				button("Reiniciar",app.game.command.bind("restart"))
				button("Menú principal",app.game.command.bind("menu"))
			section("Estado y eventos")
			stats=text("")
			section("Consola")
			text(app.console.right(650))
		"Exportar": export_page()
		"Configuración": settings_page()

func open_capsule(key):
	var index=preload("res://runtime/capsules.gd").find(a,key)
	if index>=0: capsules.focused=a.capsules[index].uid
	capsules.chosen=key
	app.navigate("Cápsulas")

func racing_actors():
	section("Vehículo y actores generados")
	var driver=preload("res://runtime/drive.gd").player(a)
	if driver:
		button(driver.label+" · Editar vehículo",func():
			app.select(driver.id)
			app.navigate("Propiedades"))
	section("Perro y obstáculos · todo el juego")
	for key in ["dog","obstacle"]:
		var selected=d.racing[key]
		var keys=d.assets.keys().filter(func(k):return d.assets[k].get("role") in ["adorno","enemigo"] or k==selected)
		var names=keys.map(func(k):return d.assets[k].label+" · "+k)
		text("Modelo del perro" if key=="dog" else "Modelo del obstáculo")
		UI.choice(body,names,names[keys.find(selected)],func(v):update("racing",key,keys[names.find(v)]))
	section("Tráfico y peatones")
	text("Los vehículos, perros y peatones se generan durante la carrera. No son instancias fijas de este módulo.")
	number("Densidad del tráfico","course","traffic",a.course.traffic,.25,3,.05)
	button("Configurar peatones",open_capsule.bind("walkers"))
	button("Configurar restaurantes",open_capsule.bind("stops"))
	section("Conductor y animaciones")
	text("El conductor y los civiles son modelos procedurales; todavía no admiten reemplazo visual ni clips personalizados.")
	button("Duración de la cinemática",open_capsule.bind("sequence"))
	button("Importar modelos con clips",app.navigate.bind("Recursos 3D"))

func racing_events():
	section("Reglas del motor · editables")
	text("Estas reglas ya funcionan en la carrera. No es necesario duplicarlas como eventos personalizados.")
	number("Premio por adelantar ($)","racing","reward",d.racing.reward,1,10000,1)
	number("Vidas iniciales","racing","lives",d.racing.lives,1,9,1)
	number("Multa veterinario ($)","racing","fine",d.racing.fine,0,10000,1)
	button("Multa y cruces peatonales",open_capsule.bind("walkers"))
	button("Energía y agotamiento",open_capsule.bind("energy"))
	button("Compra y recuperación",open_capsule.bind("shop"))
	button("Turbo y recarga",open_capsule.bind("boost"))
	section("Reglas personalizadas · modo individual")
	text("Ejemplo: adelantar → vidas ≥ 1 → dinero +15. Las reglas personalizadas aún no se ejecutan en LAN.")

func world_options():
	if d.has("racing"): return preload("res://editor/racing.gd").inspector(self)
	number("Ancho (m)","area","width",a.width,10,2000,1)
	number("Fondo (m)","area","depth",a.depth,10,2000,1)
	color_field("Terreno","area","ground",a.ground)
	number("Luz solar","area","sun",a.sun,.1,3)
	for item in [["road","Camino"],["river","Río"]]:
		var key=item[0]
		UI.check(body,item[1],a[key],func(v): update("area",key,v))
		if a[key]:
			var axis="road_x" if key=="road" else "river_z"
			var limit=(a.width if key=="road" else a.depth)*.5
			number("Centro (m)","area",axis,a[axis],-limit,limit)
			number("Ancho (m)","area",key+"_width",a[key+"_width"],1,40)
	section("Mapa")
	UI.check(body,"Rejilla",app.stage.grid,func(v):
		app.stage.grid=v
		app.stage.redraw())
	UI.check(body,"Etiquetas",app.stage.names,func(v):
		app.stage.names=v
		app.stage.redraw())
	UI.check(body,"Ajustar a 0,5 m",app.stage.snap,func(v):app.stage.snap=v)

func new_area():
	var copy=d.duplicate(true)
	copy.levels.append(Model.level("Área "+str(copy.levels.size()+1)))
	app.commit(copy,"Área creada")
	app.switch_level(copy.levels.size()-1)

func objects():
	var char_only=app.page!="Propiedades"
	var visible=a.objects.filter(func(item):return not char_only or item.role in ["jugador","enemigo"])
	var labels=visible.map(func(item):return item.label+" · "+item.id.left(6))
	if visible:
		var picker=UI.choice(body,labels,o.label+" · "+o.id.left(6) if o else "",func(t):
			app.select(visible[labels.find(t)].id))
		if not o: picker.text="Buscar instancia…"
	if app.page=="Personajes": preload("res://editor/character3.gd").panel(self)
	if not o:
		text("Selecciona una instancia o arrastra un recurso al escenario.")
		section("Área actual")
		UI.label(body,a.name,19)
		text("%d × %d m  ·  %d instancias"%[a.width,a.depth,a.objects.size()])
		for item in a.objects:
			if item.role in ["jugador","salida","edificio","enemigo","puente"]:
				button(item.label+"    ›",func():
					app.select(item.id))
		section("Navegación")
		text("Clic en la vista y WASD/flechas para navegar; Q/E para bajar/subir. Botón derecho: órbita. Rueda: zoom. Mano o botón central: desplazar. Centrar encuadra el objeto seleccionado.")
		return
	text(o.id)
	line("Nombre","object","label",o.label)
	section("Modelo")
	var keys=d.assets.keys()
	var names=keys.map(func(k):return d.assets[k].label+" · "+k.left(6))
	UI.choice(body,names,names[keys.find(o.asset)],func(v):update("object","asset",keys[names.find(v)]))
	UI.choice(body,Model.ROLES,o.role,func(v):
		var copy=d.duplicate(true)
		Model.set_role(Model.locate(copy.levels[app.idx],o.id),v)
		app.commit(copy,"Componente asignado"))
	UI.check(body,"Bloquear",o.locked,func(v):update("object","locked",v))
	UI.check(body,"Ocultar",o.hidden,func(v):update("object","hidden",v))
	if o.locked: return
	if app.page=="Animaciones":
		var player=Library.animator(app.stage.world.nodes[o.id]) if app.stage.world.nodes.has(o.id) else null
		if not player or not o.has("animations"): text("Sin clips o sin rol de personaje"); return
		var clips=Array(player.get_animation_list())
		for k in o.animations:
			text(k)
			UI.choice(body,clips,o.animations[k],func(v):
				update("animations",k,v)
				Library.animate(app.stage.world.nodes[o.id],app.obj(),k))
		return
	section("Transformación")
	number("X (m)","object","x",o.x,-a.width*.5,a.width*.5)
	number("Y (m)","object","y",o.y,-120,120)
	number("Z (m)","object","z",o.z,-a.depth*.5,a.depth*.5)
	number("Giro (°)","object","angle",o.angle,-360,360,1)
	number("Escala","object","scale",o.scale,.05,50,.05)
	color_field("Material","object","tint",o.tint)
	if o.tint: button("Restaurar material",update.bind("object","tint",""))
	section("Comportamiento")
	for key in o.components: number(bindings.get(key,key),"components",key,o.components[key],0,1000,1 if key=="required" else .1)

func rules(): event_editor.draw(self)

func change_rule(i,k,v):
	var copy=d.duplicate(true)
	if k: copy.rules[i][k]=v
	else: copy.rules.remove_at(i)
	app.commit(copy,"Eventos actualizados",false)

func audio_page():
	if app.flat:
		section("Sonido por evento")
		for key in d.sounds:
			text(key.capitalize())
			UI.choice(body,["salto","premio","pulso","impacto","daño","paso","cura","victoria","derrota"],d.sounds[key],func(v):update("sounds",key,v))
		section("Biblioteca")
	number("Volumen","project","volume",d.volume,0,1,.05)
	number("Tempo (BPM)","project","tempo",d.tempo,40,200,1)
	UI.choice(body,Model.SOUNDS,audio_key,func(v):
		audio_key=v
		draw())
	if d.audio.has(audio_key):
		var e=d.audio[audio_key]
		text(e.label)
		line("Licencia o permiso","sound","license",e.license)
		button("Restaurar sonido original",func():
			var copy=d.duplicate(true)
			copy.audio.erase(audio_key)
			app.commit(copy,"Sonido restaurado",false))
	else: text("Síntesis local")
	button("Escuchar",s.listen.bind(audio_key),true)
	button("Detener audio",s.listen.bind(""))
	button("Asignar WAV, OGG o MP3",func():
		app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.wav,*.ogg,*.mp3 ; Audio"],func(p):s.import_sound(p,audio_key)))
	feedback()

func resources():
	button("+ Importar GLB o glTF",app.import_dialog,true)
	var keys=d.assets.keys()
	if not asset_key in keys: asset_key=keys.back()
	UI.choice(body,keys,asset_key,func(k):
		asset_key=k
		draw())
	var e=d.assets[asset_key]
	text(e.label+" · "+e.get("license","")+" · "+e.get("author",""))
	if e.get("local") and e.has_all(["faces","animations","bones","author"]):
		text("%d caras · %d clips · %s"%[e.faces,e.animations.size(),"Con esqueleto" if e.bones else "Sin esqueleto"])
		line("Nombre","asset","label",e.label)
		line("Autor","asset","author",e.author)
		line("Licencia o permiso","asset","license",e.license)
	section("KayKit · CC0")
	UI.check(body,"Catálogo en línea",s.provider_enabled,func(v):
		s.provider_enabled=v
		s.settings()
		draw())
	if s.provider_enabled:
		var find=LineEdit.new()
		find.placeholder_text="Buscar héroe, skeleton…"
		find.text=provider_search
		body.add_child(find)
		var results=UI.column(body)
		var show_items=func(query):
			provider_search=query
			UI.clear(results)
			for k in s.remote:
				var asset=s.remote[k]
				if query and not query.to_lower() in (asset.label+" "+asset.tags).to_lower(): continue
				if d.assets.values().any(func(item): return item.get("sha256")==asset.sha256): continue
				UI.action(results,"↓  "+asset.label,func(): s.download(asset,ProjectSettings.globalize_path("user://downloads"),func(p):s.import_glb(p,asset)))
		find.text_changed.connect(show_items)
		show_items.call(provider_search)
	feedback()

func feedback(): s.progress=text(s.info)

func agent():
	var opts=s.models.keys()
	var names=opts.map(func(k):return s.models[k].label)
	UI.choice(body,names,s.models[s.selected_model].label,func(v): s.choose_catalog(opts[names.find(v)]))
	var model=s.models[s.selected_model]
	text("%s · %.2f GB · Q4_K_M"%[model.license,model.bytes/1e9])
	if s.model_path: text(s.model_path.get_file())
	if FileAccess.file_exists(s.model_dir.path_join(model.file)):
		button("Eliminar del disco…",func():app.confirm("¿Mover "+model.label+" a la papelera?",s.remove_model))
	else: button("Descargar / reanudar",func():s.download(model,s.model_dir,s.choose_model))
	button("Usar GGUF local",func():app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.gguf ; Modelo local"],s.choose_model))
	section("Instrucción")
	var prompt=TextEdit.new()
	prompt.placeholder_text="Añade una moneda en x=280, y=520" if app.flat else "Añade un cedro en x=7 y z=9"
	prompt.text=s.prompt
	prompt.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	prompt.custom_minimum_size.y=87
	body.add_child(prompt)
	if not app.flat:
		var suggestions=VBoxContainer.new()
		button("Buscar diseños locales sin gastar tokens",func():
			UI.clear(suggestions)
			var kit=preload("res://runtime/arsenal.gd")
			var hits=kit.search(prompt.text)
			if hits.is_empty(): UI.label(suggestions,"Sin coincidencias. Prueba tanqueta, zombi o ajedrez.",13)
			for design in hits:
				UI.action(suggestions,design+" · revisar diseño",s.ask.bind("Genera con Blender "+design)))
		body.add_child(suggestions)
	button("Generar plan",func():s.ask(prompt.text),true)
	button("Cancelar / liberar modelo",s.cancel)
	if s.proposal:
		button("Confirmar cambios",func():app.confirm("¿Aplicar las %d operaciones del plan?"%s.proposal.ops.size(),s.accept),true)
	feedback()
	section("Historial")
	for m in d.memory.slice(-3): text(m.request)

func export_page():
	UI.choice(body,Build.PLATFORMS.keys().filter(func(k):return k!="Linux" or OS.has_feature("editor")),s.platform,func(v):
		s.platform=v
		draw())
	line("Nombre","project","name",d.name)
	text("Versión")
	UI.field(body,s.version,func(v):s.version=v)
	if s.platform=="Android":
		text("APK de prueba · ARM64 y x86-64 · identificador")
		UI.field(body,s.package,func(v):s.package=v)
		text("Firma de depuración local. Instala las herramientas en Configuración.")
	if s.platform=="Web": text("HTML y WebAssembly · requiere alojamiento HTTP y WebGL 2")
	number("Ancho","graphics","width",d.graphics.width,320,3840,1)
	number("Alto","graphics","height",d.graphics.height,480,2160,1)
	number("FPS","graphics","fps",d.graphics.fps,20,240,1)
	if not app.flat: number("Distancia","graphics","distance",d.graphics.distance,25,500,1)
	if not app.flat: UI.check(body,"Sombras",d.graphics.shadows,func(v): update("graphics","shadows",v))
	button("Elegir carpeta y compilar",func():app.choose(FileDialog.FILE_MODE_OPEN_DIR,[],s.export_game),true)
	button("Cancelar",s.cancel)
	if s.output: button("Abrir resultado",func():OS.shell_show_in_file_manager(s.output))
	feedback()

func settings_page():
	section("Actualizaciones del editor")
	var updater=preload("res://editor/updater.gd")
	var version=updater.version_at(updater.directory())
	text(version if version else "Versión de desarrollo")
	text("Guarda el proyecto y vuelve a Inicio → Buscar actualizaciones para instalar o restaurar una versión.")
	if app.home: button("Volver a Inicio",app.go_home)
	text(OS.get_processor_name())
	text(s.hardware.summarize())
	text(RenderingServer.get_video_adapter_name()+" · "+RenderingServer.get_current_rendering_method())
	var mem=OS.get_memory_info()
	var dir=DirAccess.open("user://")
	text("RAM disponible %.1f GB\nDisco libre %.1f GB"%[mem.get("available",0)/1e9,dir.get_space_left()/1e9])
	section("Procesamiento")
	text("0 capas usa la CPU. Híbrido reparte el modelo. GPU intenta cargar todas las capas con Vulkan. Reduce las capas si falta memoria.")
	if s.cuda_available():
		UI.check(body,"CUDA local en lugar de Vulkan",s.cuda,func(v):
			s.cuda=v
			s.settings())
	else: text("Vulkan incluido. CUDA opcional requiere el servidor compatible en tools/llama-cuda y controlador NVIDIA.")
	var available=["CPU","Híbrido","GPU"]
	UI.choice(body,available,"CPU" if s.ai.config.gpu==0 else ("GPU" if s.ai.config.gpu>=99 else "Híbrido"),func(v):
		s.ai.config.gpu=[0,18,99][available.find(v)]
		s.settings()
		draw())
	button("Detectar configuración",func():
		s.ai.config.gpu=s.hardware.recommended(s.hardware.sample())
		s.ai.config.threads=clampi(OS.get_processor_count()-2,1,8)
		s.settings()
		draw())
	text("Hilos limita el trabajo de CPU. Contexto es la memoria de la petición. Tokens limita la respuesta. Temperatura baja reduce variaciones. Razonar consume más tokens.")
	text("Predeterminado · "+(s.model_path.get_file() if s.model_path else "ningún GGUF local"))
	button("Elegir modelo predeterminado",app.navigate.bind("Asistente IA"))
	for key in ["threads","gpu","context","tokens","temperature"]:
		var ranges={"threads":["Hilos",1,64,1],"gpu":["Capas GPU",0,100,1],"context":["Contexto",1024,32768,512],"tokens":["Tokens",64,4096,32],"temperature":["Temperatura",0,1.8,.05]}[key]
		UI.number(body,ranges[0],s.ai.config[key],ranges[1],ranges[2],ranges[3],func(v):
			s.ai.config[key]=v
			s.settings())
	UI.check(body,"Razonamiento",s.ai.config.thinking,func(v):
		s.ai.config.thinking=v
		s.settings())
	button("Carpeta de modelos",func(): app.choose(FileDialog.FILE_MODE_OPEN_DIR,[],func(path):
		s.model_dir=path
		s.settings()))
	section("Añadir modelo por URL")
	var url=LineEdit.new()
	url.placeholder_text="https://…/modelo.gguf"
	body.add_child(url)
	var digest=LineEdit.new()
	digest.placeholder_text="SHA-256 publicado"
	body.add_child(digest)
	button("Descargar GGUF",func():s.add_url(url.text.strip_edges(),digest.text.strip_edges()))
	section("Dependencias")
	var build=Build.new()
	for pair in [["llama.cpp",s.ai.executable],["TripoSR",s.lab_script],["Java",build.java.path_join("bin/java.exe")],["Android",build.sdk.path_join("build-tools/36.0.0/lib/apksigner.jar")]]:
		text(pair[0]+" · "+("disponible" if FileAccess.file_exists(pair[1]) else "sin instalar"))
	button("Licencia del SDK Android",func():OS.shell_open("https://developer.android.com/studio/terms"))
	button("Instalar Java y Android",func():app.confirm("Al continuar aceptas la licencia del SDK Android enlazada en Configuración y la instalación local de Temurin 17. ¿Continuar?",s.install.bind("Android")))
	button("Instalar TripoSR",func():app.confirm("Descargar TripoSR, Python, PyTorch y pesos en este equipo. Requiere varios GB. ¿Continuar?",s.install.bind("TripoSR")))
	feedback()

func open_asset_studio():
	preload("res://editor/asset_studio.gd").new().open(app)
