extends ConfirmationDialog
const UI=preload("res://editor/ui.gd")
const Guide=preload("res://ai/guide.gd")
const M=preload("res://runtime/model.gd")
var s=preload("res://editor/services.gd").new()
var guide=Guide.new()
var home
var page="Guía"
var panel:
	get: return self
var dimension_type
var note
var line
var status
var prompt
var idea
var actors
var templates
var models
var review
var confirm_plan
var settings={"orientation":"Automático","quality":"Automático","platform":"Automático","idea":"","name":"","create":false}
var choice=0
var actor=0
var proposal={}
var ready_text="¡Tu diseño inicial está listo! 🎉 Ahora puedes comenzar a explotar tu creatividad"

func setup(owner_home,dimension):
	home=owner_home
	dimension_type=dimension
	var flat=dimension_type=="2D"
	choice=2 if flat else 0
	title="Crear videojuego "+dimension_type
	ok_button_text="Crear con plantilla"
	cancel_button_text="Volver"
	dialog_hide_on_ok=false
	var root=UI.row(self)
	root.add_theme_constant_override("separation",18)
	var left=UI.scroll_panel(root,390)
	var right=UI.scroll_panel(root,390)
	left.add_theme_constant_override("separation",4)
	right.add_theme_constant_override("separation",5)
	UI.section(left,"01    Tu idea · "+dimension_type)
	UI.label(left,"¿Qué videojuego tienes en mente?")
	idea=TextEdit.new()
	idea.placeholder_text="Describe tu idea o deja las preguntas en blanco."
	idea.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	idea.custom_minimum_size.y=68
	left.add_child(idea)
	line=LineEdit.new()
	line.placeholder_text="Nombre del proyecto · opcional"
	left.add_child(line)
	UI.label(left,"¿Tienes algún personaje o vehículo pensado?")
	prompt=LineEdit.new()
	prompt.placeholder_text="Para Qwen · por ejemplo, un deportivo"
	left.add_child(prompt)
	UI.choice(left,["Usar la biblioteca","Crear después de abrir"],"Usar la biblioteca",func(v):settings.create=v.begins_with("Crear"))
	UI.section(left,"02    Pantalla y estilo")
	for pair in [["Orientación","orientation",["Horizontal","Vertical"]],["Destino","platform",["Windows","Android","Web"]],["Color de interfaz" if flat else "Perfil gráfico","quality",["Menta","Ámbar","Coral"] if flat else Guide.Q.OPTIONS.slice(0,4)]]:
		UI.label(left,pair[0],13,UI.DIM)
		UI.choice(left,["Automático"]+pair[2],"Automático",func(v): settings[pair[1]]=v)
	UI.section(right,"03    Elige el punto de partida")
	var options=Guide.TITLES.slice(2) if flat else Guide.TITLES.slice(0,2)
	templates=UI.choice(right,options,options[0],func(v):
		choice=Guide.TITLES.find(v)
		populate())
	actors=UI.choice(right,Guide.LABELS[choice],Guide.LABELS[choice][0],func(v):actor=Guide.LABELS[choice].find(v))
	var row=UI.row(right)
	UI.stretch(UI.action(row,"Desde cero",blank))
	UI.stretch(UI.action(row,"Sorpréndeme",surprise))
	UI.section(right,"Diseñar con IA local")
	s.app=self
	add_child(s)
	s.ai.proposal.disconnect(s.review)
	s.ai.proposal.connect(receive)
	s.ai.status.connect(message)
	s.ai.delta.connect(func(t):message("Qwen está generando el plan · %d caracteres"%t.length()))
	models=UI.choice(right,s.models.values().map(func(e):return e.label),s.models[s.selected_model].label,func(v):
		if s.target or s.ai.pid>0: return
		for key in s.models:
			if s.models[key].label==v: s.choose_catalog(key))
	note=UI.label(right,"",13,UI.DIM,true)
	var buttons=UI.row(right)
	UI.stretch(UI.action(buttons,"Importar GGUF",import_model))
	UI.stretch(UI.action(buttons,"Descargar",func():s.download(s.models[s.selected_model],s.model_dir,s.choose_model)))
	var controls=UI.row(right)
	UI.stretch(UI.action(controls,"Pedir propuesta",ask,true))
	UI.action(controls,"Cancelar IA",func():
		s.cancel()
		message("Proceso cancelado"))
	review=UI.label(right,"La IA elige entre las bases disponibles. Revisa el resultado antes de crearlo.",14,UI.DIM,true)
	confirm_plan=UI.action(right,"Usar esta propuesta",func():create(proposal),true)
	confirm_plan.hide()
	status=UI.label(right,"",14,UI.ACCENT,true)
	confirmed.connect(template_start)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)
	draw()

func message(txt):
	if is_instance_valid(status): status.text=txt

func _process(_dt):
	if s.target: message("Descarga · %.1f MB"%((s.offset+s.request.get_downloaded_bytes())/1048576.0))

func draw():
	if not is_instance_valid(note): return
	var entry=s.models[s.selected_model]
	note.text=("Activo · "+s.model_path.get_file()) if FileAccess.file_exists(s.model_path) else ("Sin instalar · %.2f GB · "%(entry.bytes/1e9)+entry.license)

func import_model():
	var file=FileDialog.new()
	file.file_mode=FileDialog.FILE_MODE_OPEN_FILE
	file.access=FileDialog.ACCESS_FILESYSTEM
	file.filters=PackedStringArray(["*.gguf ; GGUF"])
	file.file_selected.connect(s.choose_model)
	file.visibility_changed.connect(func():
		if not file.visible: file.queue_free())
	add_child(file)
	file.popup_centered_ratio(.78)

func populate():
	actors.clear()
	actor=0
	for v in Guide.LABELS[choice]: actors.add_item(v)
	actors.select(0)

func blank():
	if s.target or s.ai.pid>0: return message("Cancela la operación en curso para continuar.")
	hide()
	if dimension_type=="2D": home.new2()
	else: home.start(M.create(line.text if line.text else "Mi juego 3D"),"Proyectos")
	queue_free()

func template_start():
	create({"template":Guide.TITLES[choice],"actor":Guide.CAST[choice][actor]})

func surprise():
	var index=randi_range(2,3) if dimension_type=="2D" else randi_range(0,1)
	var plan={"template":Guide.TITLES[index],"actor":Guide.CAST[index].pick_random()}
	if dimension_type=="3D":
		plan.hour=[7,16,19,22].pick_random()
		plan.effects=[["rain","fog"],["cycle"],["reflections","forest"]].pick_random()
	create(plan)

func ask():
	if s.target or s.ai.pid>0: return message("Espera a que termine la operación.")
	if not FileAccess.file_exists(s.model_path): return message("Descarga o importa un GGUF para pedir una propuesta.")
	confirm_plan.hide()
	proposal={}
	s.ai.model=s.model_path
	var d=Guide.P.create("Base 2D") if dimension_type=="2D" else M.create("Base 3D")
	s.ai.ask((idea.text+" "+prompt.text).left(800)+" · "+settings.platform+" · "+settings.quality,guide,d,0,"")

func receive(value):
	if not Guide.build(dimension_type,value,settings):
		confirm_plan.hide()
		return message("No puedo crear esta combinación con las plantillas y capacidades disponibles. Puedes elegir una base manual.")
	proposal=value
	var i=Guide.TITLES.find(value.template)
	review.text=value.template+" · "+Guide.LABELS[i][Guide.CAST[i].find(value.actor)]
	if dimension_type=="3D":
		review.text+=" · %02d h · "%value.hour+value.profile+"\n"+", ".join(value.effects.map(func(k):return Guide.C.spec(k).name))
	confirm_plan.show()
	message("Propuesta lista para revisar · %d tokens"%s.ai.usage.get("total_tokens",0))

func create(plan):
	if s.target or s.ai.pid>0: return message("Cancela la operación en curso para continuar.")
	settings.name=line.text
	settings.idea=idea.text
	message("Preparando "+plan.template+"…")
	await get_tree().process_frame
	var d=Guide.build(dimension_type,plan,settings)
	if not d: return message("La combinación no es válida. Prueba otra plantilla o perfil.")
	message("Base validada · %d áreas y %d recursos"%[d.levels.size(),d.assets.size()])
	await get_tree().process_frame
	var dest="Mundos"
	if settings.create: dest="Personajes" if dimension_type=="2D" else ("Modelos 3D" if d.has("racing") else "Laboratorio 3D")
	hide()
	home.start(d,dest)
	home.current.services.platform="Android" if settings.platform=="Android" else ("Web" if settings.platform=="Web" else "Windows")
	home.current.message(ready_text)
	queue_free()
