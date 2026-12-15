extends RefCounted
const M=preload("res://runtime/model.gd")
const UI=preload("res://editor/ui.gd")
const F=preload("res://editor/platforms.gd")
const Flow=preload("res://runtime/progression.gd")
var app
var p:
	get: return app.panel
var selected=0
var draft={}
var world_details=false
var area_prompt=""
var prompt_area=-1

static func step(kind,area,title):
	return {"id":M.uid(),"label":title,"type":kind,"area":area,"next":"","alt":"","optional":false,"metric":"puntos","key":"contador","target":100}

func alter(job,v=null):
	var copy=p.d.duplicate(true)
	if not copy.has("sequence"): copy.sequence=[]
	var seq=copy.sequence
	if job=="add":
		seq.append(step(v,app.idx,v+" "+str(seq.size()+1)))
		selected=seq.size()-1
	elif job=="linear":
		for i in copy.levels.size(): seq.append(step("Área",i,copy.levels[i].name))
		seq.append(step("Final",0,"Victoria"))
		selected=0
	elif job=="delete":
		var id=seq[selected].id
		seq.remove_at(selected)
		for n in seq:
			if n.next==id: n.next=""
			if n.alt==id: n.alt=""
	elif job=="move":
		var end=clampi(selected+v,0,seq.size()-1)
		seq.insert(end,seq.pop_at(selected))
		selected=end
	else: seq[selected][job]=v
	app.commit(copy,"Progresión actualizada",false)

func draw(panel):
	app=panel.app
	var seq=p.d.get("sequence",[])
	var mission=app.page=="Misiones"
	if not mission:
		p.line("Historia","project","story",p.d.story)
		p.line("Objetivo visible","project","goal",p.d.goal)
		if not seq: p.button("Conectar áreas existentes",alter.bind("linear"),true)
		p.button("+ Crear un área",app.navigate.bind("Mundos"))
		var h=UI.row(p.body)
		var kind=UI.choice(h,Flow.TYPES,"Área",func(_v):pass)
		UI.action(h,"+ Paso",func():alter("add",Flow.TYPES[kind.selected]))
	else:
		p.text("Define objetivos y elige qué hacer si no se cumplen.")
		p.button("+ Misión",alter.bind("add","Misión"),true)
	p.section("Ruta" if not mission else "Objetivos")
	var labels=[]
	var rows=[]
	for i in seq.size():
		var n=seq[i]
		labels.append("%02d · %s"%[i+1,n.label])
		if not mission or n.type=="Misión": rows.append(i)
	if not rows: return
	if selected not in rows: selected=rows[0]
	var tree=ItemList.new()
	tree.custom_minimum_size.y=144
	tree.add_theme_font_size_override("font_size",12)
	p.body.add_child(tree)
	var ids=seq.map(func(n):return n.id)
	for i in rows:
		var n=seq[i]
		var dest=str(ids.find(n.next)+1) if n.next else (str(i+2) if i+1<seq.size() else "Fin")
		if n.type=="Final": dest="Fin"
		if n.alt: dest+=" / "+str(ids.find(n.alt)+1)
		tree.add_item("%02d   %s  →  %s"%[i+1,n.label.left(20),dest])
		tree.set_item_tooltip(tree.item_count-1,n.type+" · "+n.label)
	tree.select(rows.find(selected))
	tree.ensure_current_is_visible.call_deferred()
	tree.item_selected.connect(func(row):
		selected=rows[row]
		p.draw())
	var entry=seq[selected]
	p.section(entry.type)
	UI.field(p.body,entry.label,func(v):alter("label",v.left(240)))
	var edit=UI.row(p.body)
	UI.action(edit,"↑",alter.bind("move",-1))
	UI.action(edit,"↓",alter.bind("move",1))
	UI.action(edit,"Eliminar paso",alter.bind("delete"))
	if entry.type in ["Área","Jefe"]:
		var areas=[]
		for i in p.d.levels.size(): areas.append("%02d · %s"%[i+1,p.d.levels[i].name])
		UI.choice(p.body,areas,areas[entry.area],func(v):alter("area",areas.find(v)))
		p.button("Editar área",func():
			app.switch_level(int(entry.area))
			app.navigate("Mundos"))
	if entry.type=="Final": return
	p.text("Siguiente")
	UI.choice(p.body,["En orden"]+labels,labels[ids.find(entry.next)] if entry.next else "En orden",func(v):alter("next",ids[labels.find(v)] if labels.has(v) else ""))
	p.text("Ruta alternativa por debajo del objetivo")
	UI.choice(p.body,["Sin desvío"]+labels,labels[ids.find(entry.alt)] if entry.alt else "Sin desvío",func(v):alter("alt",ids[labels.find(v)] if labels.has(v) else ""))
	if entry.type=="Misión": UI.check(p.body,"Opcional",entry.optional,func(v):alter("optional",v))
	if entry.type=="Misión" or entry.alt:
		UI.choice(p.body,Flow.METRICS,entry.metric,func(v):alter("metric",v))
		if entry.metric=="variable": UI.field(p.body,entry.key,func(v):alter("key",v.left(64)))
		UI.number(p.body,"Objetivo ≥",entry.target,0,100000,1,func(v):alter("target",v))

# The world list is the primary navigation; creation and technical settings are separate.
static func preview(a,flat):
	var img=Image.create(96,36,false,Image.FORMAT_RGBA8)
	img.fill(Color.from_string(a.ground,Color("476477")))
	var h=float(a.height if flat else a.depth)
	var w=float(a.width)
	var scale=minf(96.0/w,36.0/h)
	var offset=Vector2((96-w*scale)*.5,(36-h*scale)*.5)
	var stride=maxi(1,ceili(a.objects.size()/800.0))
	for i in range(0,a.objects.size(),stride):
		var o=a.objects[i]
		if o.hidden: continue
		var role=o.role
		var color=Color("86aa6b") if role in ["suelo","sólido","árbol","móvil"] else Color("c3a98d")
		if role in ["jugador","salida"]: color=Color("f9ed82")
		elif role in ["enemigo","jefe","patrulla","saltador","volador","perseguidor","tirador"]: color=Color("dc776f")
		elif role=="adorno": color=Color("648e92")
		var x=float(o.x)+(0 if flat else w*.5)
		var y=float(o.y) if flat else float(o.z)+h*.5
		var ow=clampi(ceili(float(o.get("w",3))*scale),2,96)
		var oh=clampi(ceili(float(o.get("h",3))*scale),2,36)
		if flat and role=="adorno": continue
		var rect=Rect2i(roundi(offset.x+x*scale-ow*.5),roundi(offset.y+y*scale-oh*.5),ow,oh)
		rect=rect.intersection(Rect2i(0,0,96,36))
		if rect.has_area(): img.fill_rect(rect,color)
	return ImageTexture.create_from_image(img)

func areas(panel):
	app=panel.app
	if prompt_area!=app.idx:
		area_prompt=""
		prompt_area=app.idx
	p.section("Mis mundos · "+str(p.d.levels.size()))
	var list=ItemList.new()
	list.custom_minimum_size.y=158
	list.fixed_icon_size=Vector2i(64,28)
	list.add_theme_font_size_override("font_size",13)
	p.body.add_child(list)
	for i in p.d.levels.size():
		var a=p.d.levels[i]
		var boss=a.objects.any(func(o):return o.role=="jefe") or p.d.get("sequence",[]).any(func(n):return n.type=="Jefe" and n.area==i)
		var kind="Jefe · " if boss else ""
		var size_text="%d × %d %s"%[a.width,a.height if app.flat else a.depth,"px" if app.flat else "m"]
		list.add_item("%02d · %s%s"%[i+1,kind,a.name],preview(a,app.flat))
		list.set_item_tooltip(i,a.name+" · "+size_text+" · "+str(a.objects.size())+" objetos · Vista esquemática")
	list.select(app.idx)
	list.ensure_current_is_visible.call_deferred()
	list.item_selected.connect(func(i):app.switch_level(i))
	p.button("+ Nueva área" if not p.d.has("racing") else "+ Nuevo circuito",new_area_dialog,true).disabled=p.d.levels.size()>=100
	var actions=UI.row(p.body)
	var up=UI.stretch(UI.action(actions,"↑",move_area.bind(-1)))
	up.disabled=app.idx==0
	up.tooltip_text="Mover el área antes de la anterior"
	var down=UI.stretch(UI.action(actions,"↓",move_area.bind(1)))
	down.disabled=app.idx==p.d.levels.size()-1
	down.tooltip_text="Mover el área después de la siguiente"
	UI.stretch(UI.action(actions,"Duplicar",duplicate_area)).disabled=p.d.levels.size()>=100
	p.button("Eliminar área…",func():app.confirm("¿Eliminar "+app.area().name+"? Se puede deshacer.",remove_area)).disabled=p.d.levels.size()==1
	p.section("Área seleccionada")
	p.line("Nombre","area","name",p.a.name)
	p.text(("%d × %d %s · %d objetos")%[p.a.width,p.a.height if app.flat else p.a.depth,"px" if app.flat else "m",p.a.objects.size()])
	if p.d.has("racing"):
		p.text("Recorrido completo: %d m · módulo repetido cada %d m"%[p.a.course.length,p.a.depth])
		p.button("Ver mapa del recorrido",func():app.show_stage_view("Recorrido"),true)
		p.button("Ver módulo 3D",func():app.show_stage_view("3D"))
		p.button("Probar desde el punto del mapa",app.preview_route)
		p.text("Selecciona la distancia en el mapa. La prueba comienza allí con energía completa y no guarda progreso.")
		for stop in preload("res://runtime/journey.gd").layout(p.a):
			p.text("%s · %d m"%[stop.name,roundi(stop.at)])
		p.button("Configurar restaurantes",p.open_capsule.bind("stops"))
	area_ai(panel)
	p.button(("Ocultar" if world_details else "Mostrar")+" propiedades y ajustes",func():
		world_details=not world_details
		p.draw())
	if world_details: p.section("Propiedades del área")
	return world_details

func area_ai(panel):
	var s=panel.app.services
	p.section("IA · Solo esta área")
	var input=TextEdit.new()
	input.placeholder_text="Describe qué tendrá esta área o qué quieres cambiar…"
	input.text=area_prompt
	input.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	input.custom_minimum_size.y=90
	p.body.add_child(input)
	input.text_changed.connect(func():area_prompt=input.text)
	if not FileAccess.file_exists(s.model_path):
		p.text("Selecciona o descarga un modelo local para generar.")
		var keys=s.models.keys()
		var names=keys.map(func(k):return s.models[k].label)
		UI.choice(p.body,names,s.models[s.selected_model].label,func(v):s.choose_catalog(keys[names.find(v)]))
		p.button("Descargar modelo",func():s.download(s.models[s.selected_model],s.model_dir,s.choose_model))
		p.button("Importar GGUF local",func():app.choose(FileDialog.FILE_MODE_OPEN_FILE,["*.gguf ; Modelo local"],s.choose_model))
	else:
		p.text("Modelo · "+s.model_path.get_file())
		p.button("Generar propuesta",func():ask_area(s,area_prompt),true)
	if s.area_only:
		if s.proposal and s.level==app.idx and s.revision==app.db.revision:
			p.button("Aplicar propuesta a esta área",func():app.confirm("¿Aplicar el plan solo a "+app.area().name+"?",s.accept),true)
		p.button("Cancelar IA",func():
			s.cancel()
			p.draw())
	p.feedback()

func ask_area(s,request):
	if request.strip_edges().is_empty(): return app.message("Describe primero qué quieres crear o cambiar")
	var prefix="Modifica únicamente el área actual %d. "%(app.idx+1)
	if app.flat and app.area().objects.is_empty(): prefix="Construye una única área jugable en el área actual %d. "%(app.idx+1)
	s.ask(prefix+request,true)
	p.draw()

func new_area_dialog():
	if app.game: return
	var flat=app.flat
	var race=p.d.has("racing")
	var dlg=ConfirmationDialog.new()
	dlg.title="Nuevo circuito" if race else "Nueva área"
	dlg.ok_button_text="Crear área"
	dlg.cancel_button_text="Cancelar"
	var root=UI.column(dlg)
	root.custom_minimum_size.x=420
	draft={"width":4096 if flat else 200,"height":720 if flat else 200,"travel":2400 if race else 0,"environment":"Exterior","theme":"Ciudad" if race else "Vacía"}
	UI.label(root,"Nombre del área")
	var field=LineEdit.new()
	field.text="Área "+str(p.d.levels.size()+1)
	root.add_child(field)
	UI.label(root,"Punto de partida")
	var themes=["Ciudad","Campo","Costa","Volcanes"] if race else (["Vacía","Básico","Bosque","Fortaleza"] if flat else ["Vacía","Bosque","Camino"])
	UI.choice(root,themes,draft.theme,func(v):draft.theme=v)
	var unit="px" if flat else "m"
	if not race:
		UI.number(root,"Ancho · "+unit,draft.width,256 if flat else 10,100000 if flat else 2000,1,func(v):draft.width=v)
		UI.number(root,("Alto" if flat else "Fondo")+" · "+unit,draft.height,256 if flat else 10,50000 if flat else 2000,1,func(v):draft.height=v)
		UI.choice(root,["Exterior","Noche","Interior","Desierto"],draft.environment,func(v):draft.environment=v)
	UI.number(root,"Recorrido · "+unit,draft.travel,200 if race else 0,50000 if race else 100000,1,func(v):draft.travel=v)
	UI.section(root,"¿Qué te gustaría encontrar aquí?")
	var idea=TextEdit.new()
	idea.placeholder_text="Opcional · Describe el área para que la IA la prepare."
	idea.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	idea.custom_minimum_size.y=100
	root.add_child(idea)
	UI.label(root,"Si escribes una idea, podrás revisar una propuesta de IA sin alterar los demás mundos. Para que la IA elija la plantilla 2D, selecciona Vacía.",13,UI.DIM,true)
	dlg.dialog_hide_on_ok=false
	dlg.confirmed.connect(func():
		draft.name=field.text.strip_edges().left(80)
		var instruction=idea.text
		if create_area():
			dlg.hide()
			if instruction.strip_edges():
				prompt_area=app.idx
				area_prompt=instruction
				if FileAccess.file_exists(app.services.model_path): ask_area(app.services,instruction)
				else:
					p.draw()
					app.message("Área creada. Configura un GGUF para generar tu propuesta."))
	dlg.visibility_changed.connect(func():
		if not dlg.visible: dlg.queue_free())
	app.add_child(dlg)
	dlg.popup_centered()

func create_area():
	var copy=app.db.data.duplicate(true)
	var i=copy.levels.size()
	if i>=100:
		app.message("Máximo 100 áreas")
		return false
	var title=draft.get("name","Área "+str(i+1))
	if title.is_empty(): title="Área "+str(i+1)
	if copy.has("racing"):
		if not preload("res://editor/racing.gd").circuit(copy,draft.theme,draft.travel,1.0): return false
		copy.levels.back().name=title
	else:
		var a=F.area(title,draft.width,draft.height,p.a.grid) if app.flat else M.level(title)
		copy.levels.append(a)
		if app.flat:
			if draft.theme!="Vacía":
				if draft.width<1280 or draft.height<720:
					app.message("La plantilla requiere al menos 1280 × 720 px")
					return false
				F.build(copy,i,draft.theme)
		else:
			a.width=draft.width
			a.depth=draft.height
			if draft.theme!="Vacía":
				a.road=true
				for pair in [["knight",0,0],["arco",0,-a.depth*.4]]:
					if not copy.assets.has(pair[0]):
						app.message("La plantilla necesita el caballero y el portal")
						return false
					a.objects.append(M.instance(pair[0],copy.assets[pair[0]],pair[1],pair[2]))
				if draft.theme=="Bosque" and copy.assets.has("cedro"):
					for j in 12: a.objects.append(M.instance("cedro",copy.assets.cedro,(1 if j%2 else -1)*a.width*.31,(j-6)*a.depth/14))
		a.environment=draft.environment
		a.travel=draft.travel
		if a.environment!="Exterior": a.ground={"Noche":"#152344","Interior":"#4c405b","Desierto":"#e5c485"}[a.environment]
		if not app.flat and a.environment=="Noche": a.sun=.24
	app.commit(copy,"Área creada")
	if app.db.data.levels.size()!=i+1: return false
	area_prompt=""
	app.switch_level(i)
	return true

# Remap explicit numbered destinations; implicit next-area links follow the new order.
static func remap_area_references(d,indices):
	for n in d.get("sequence",[]):
		if not indices.has(int(n.area)): return false
		n.area=indices[int(n.area)]
	for a in d.levels:
		for o in a.objects:
			if o.role=="salida" and o.components.get("target",0)>0:
				var target=int(o.components.target)-1
				if not indices.has(target): return false
				o.components.target=indices[target]+1
	for rule in d.rules:
		for action in [rule]+rule.get("then",[]):
			if action.action=="transición":
				var target=int(action.value)-1
				if not indices.has(target): return false
				action.value=indices[target]+1
	return true

func move_area(delta):
	var copy=app.db.data.duplicate(true)
	var origin=app.idx
	var dest=clampi(origin+delta,0,copy.levels.size()-1)
	if dest==origin: return
	var indices={}
	for i in copy.levels.size(): indices[i]=dest if i==origin else (origin if i==dest else i)
	var temp=copy.levels[origin]
	copy.levels[origin]=copy.levels[dest]
	copy.levels[dest]=temp
	if not remap_area_references(copy,indices): return app.message("Revisa las referencias de Historia")
	if M.check(copy): return app.message(M.check(copy))
	app.commit(copy,"Orden de áreas actualizado")
	app.switch_level(dest)

func duplicate_area():
	var copy=app.db.data.duplicate(true)
	if copy.levels.size()>=100: return
	var a=copy.levels[app.idx].duplicate(true)
	a.name=(a.name+" · copia").left(80)
	var layers={}
	var groups={}
	for l in a.get("layers",[]):
		var old=l.id
		l.id=M.uid()
		layers[old]=l.id
	for o in a.objects:
		o.id=M.uid()
		if o.has("layer"): o.layer=layers[o.layer]
		if o.get("group",""): o.group=groups.get_or_add(o.group,M.uid())
	for c in a.get("capsules",[]): c.uid=M.uid()
	copy.levels.append(a)
	app.commit(copy,"Área duplicada")
	if app.db.data.levels.size()==copy.levels.size(): app.switch_level(copy.levels.size()-1)

func remove_area():
	var copy=app.db.data.duplicate(true)
	if copy.levels.size()<=1: return
	var index=app.idx
	var indices={}
	for i in copy.levels.size():
		if i!=index: indices[i]=i if i<index else i-1
	copy.levels.remove_at(index)
	if not remap_area_references(copy,indices): return app.message("Esta área tiene referencias en Historia, salidas o reglas. Cambia sus destinos antes de eliminarla.")
	app.commit(copy,"Área eliminada")
	if app.db.data.levels.size()==copy.levels.size(): app.switch_level(mini(index,copy.levels.size()-1))
