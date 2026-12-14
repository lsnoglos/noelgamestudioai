extends RefCounted
const Shelf=preload("res://editor/shelf.gd")
const F=preload("res://editor/platforms.gd")
const UI=preload("res://editor/ui.gd")
var app
var p:
	get: return app.panel
var stage
var d
var a
var o
var body

func draw(panel):
	app=panel.app
	stage=app.stage
	d=p.d
	a=p.a
	o=p.o
	body=p.body
	match app.page:
		"Mundos": world()
		"Capas": layers()
		"Propiedades","Personajes": properties()

func world():
	p.line("Área","area","name",a.name)
	p.number("Ancho (px)","area","width",a.width,256,100000,1)
	p.number("Alto (px)","area","height",a.height,256,50000,1)
	p.number("Cuadrícula","area","grid",a.grid,1,512,1)
	p.color_field("Fondo","area","ground",a.ground)
	UI.choice(body,["Seguimiento","Fija"],a.camera,func(v):p.update("area","camera",v))
	UI.choice(body,["ambiente","fortaleza","jefe"],a.music,func(v):p.update("area","music",v))
	UI.check(body,"Mostrar retícula",stage.grid,func(v):
		stage.grid=v
		stage.queue_redraw())
	UI.check(body,"Ajustar a la cuadrícula",stage.snap,func(v):stage.snap=v)
	p.section("Tamaño del pincel · 0 usa el original")
	UI.number(body,"Ancho",stage.tile_size.x,0,8192,1,func(v):stage.tile_size.x=v)
	UI.number(body,"Alto",stage.tile_size.y,0,8192,1,func(v):stage.tile_size.y=v)
	p.section("Nueva área")
	for t in ["Vacía","Básico","Bosque","Fortaleza"]:
		p.button("+ "+t,append.bind(t))
	p.section("Rondas")
	p.number("Incremento","progression","growth",d.progression.growth,0,1,.01)
	p.number("Límite","progression","cap",d.progression.cap,1,100,1)

func append(theme):
	var copy=d.duplicate(true)
	var i=copy.levels.size()
	copy.levels.append(F.area(theme+" "+str(i+1),maxf(1280,a.width),maxf(720,a.height),a.grid))
	if theme!="Vacía": F.build(copy,i,theme)
	app.commit(copy,"Área creada")
	if app.db.data.levels.size()>i: app.switch_level(i)

func change(key,value):
	var copy=app.db.data.duplicate(true)
	var area=copy.levels[app.idx]
	var list=area.layers
	var i=stage.active_layer
	var current=list[i]
	var target=i
	match key:
		"move":
			target=clampi(i+value,0,list.size()-1)
			list.insert(target,list.pop_at(i))
		"add","duplicate":
			target=i+1
			var layer=F.layer("Capa "+str(list.size()+1))
			if key=="duplicate":
				layer=current.duplicate(true)
				layer.id=F.M.uid()
				layer.name+=" · copia"
				layer.erase("slot")
				var groups={}
				for item in area.objects.duplicate():
					if item.layer!=current.id: continue
					var next=item.duplicate(true)
					next.id=F.M.uid()
					next.layer=layer.id
					if next.get("group",""): next.group=groups.get_or_add(next.group,F.M.uid())
					area.objects.append(next)
			list.insert(target,layer)
		"remove":
			if list.size()==1 or current.locked: return app.message("Conserva una capa y desbloquéala antes de eliminar")
			area.objects=area.objects.filter(func(item):return item.layer!=current.id)
			list.remove_at(i)
			target=mini(i,list.size()-1)
		"group_visible","group_locked":
			if not current.get("group",""): return
			for layer in list:
				if layer.get("group","")==current.group: layer[key.trim_prefix("group_")]=value
		_: current[key]=value
	var reason=F.M.check(copy)
	if reason: return app.message(reason)
	stage.active_layer=target
	stage.manual_layer=true
	app.commit(copy,"Capa actualizada")

func layers():
	var l=a.layers[stage.active_layer]
	UI.field(body,l.name,func(v):change("name",v))
	var h=UI.row(body)
	UI.action(h,"↓ Atrás",change.bind("move",-1))
	UI.action(h,"↑ Adelante",change.bind("move",1))
	UI.action(h,"+ Capa",change.bind("add",0),true)
	var flags=UI.row(body)
	UI.check(flags,"Visible",l.visible,func(v):change("visible",v))
	UI.check(flags,"Bloquear",l.locked,func(v):change("locked",v))
	for t in [["Opacidad","opacity",0,1,.05],["Parallax","parallax",0,2,.05],["Velocidad","speed",-500,500,1],["Repetición","repeat",0,100000,32]]:
		UI.number(body,t[0],l[t[1]],t[2],t[3],t[4],func(v):change(t[1],v))
	p.text("Grupo · escribe el mismo nombre en varias capas. Vacía para separar.")
	UI.field(body,l.get("group",""),func(v):change("group",v.strip_edges().left(40)))
	if l.get("group",""):
		UI.check(body,"Mostrar grupo",l.visible,func(v):change("group_visible",v))
		UI.check(body,"Bloquear grupo",l.locked,func(v):change("group_locked",v))
	p.section("Instancias")
	for obj in stage.art.groups[l.id]:
		p.button(obj.label+"   ·   "+str(int(obj.x)),func():
			stage.many=[obj.id]
			app.select(obj.id)
			app.center_on())

func properties():
	p.button("Noel Character Studio 2D",app.characters,true)
	if app.page=="Personajes":
		p.section("Biblioteca entre proyectos")
		var paths=Shelf.paths()
		if not paths: p.text("Selecciona una instancia y comparte su plantilla para usarla en otros proyectos.")
		else:
			var entry=UI.choice(body,paths,paths[0],func(_s):pass)
			p.button("Incorporar a este proyecto",func():
				if not Shelf.include(app,paths[entry.selected]): app.message("No se pudo importar la plantilla"))
		if not o or not preload("res://editor/roster.gd").kind(o): return
	if stage.many.size()>1:
		var h=UI.row(body)
		UI.action(h,"Agrupar",stage.group_selection.bind(true))
		UI.action(h,"Separar",stage.group_selection.bind(false))
	if not o:
		p.text("Arrastra desde la biblioteca. Mayús añade objetos a la selección. Usa el botón derecho para desplazar la vista y la rueda para ampliar.")
		p.button("Editar capas",app.navigate.bind("Capas"))
		return
	for layer in a.layers:
		if layer.id==o.layer and layer.locked:
			p.text("Capa bloqueada · "+layer.name)
			return
	p.line("Nombre","object","label",o.label)
	p.text(o.id+"  ·  "+d.assets[o.asset].license)
	UI.check(body,"Bloquear",o.locked,func(v): p.update("object","locked",v))
	if o.locked: return
	UI.check(body,"Ocultar",o.hidden,func(v):p.update("object","hidden",v))
	var labels=a.layers.map(func(l):return l.name)
	var ids=a.layers.map(func(l):return l.id)
	UI.choice(body,labels,labels[ids.find(o.layer)],func(v):p.update("object","layer",ids[labels.find(v)]))
	for t in [["X","x",0,a.width],["Y","y",0,a.height],["Ancho","w",1,8192],["Alto","h",1,8192],["Giro","angle",-360,360]]:
		p.number(t[0],"object",t[1],o[t[1]],t[2],t[3],1)
	p.color_field("Color","object","tint",o.tint)
	p.section("Apariencia")
	var keys=d.assets.keys()
	var names=keys.map(func(k):return d.assets[k].label)
	UI.choice(body,names,d.assets[o.asset].label,func(v):p.update("object","asset",keys[names.find(v)]))
	p.section("Comportamiento y colisión")
	UI.choice(body,F.V.ROLES,o.role,func(v):
		var copy=d.duplicate(true)
		var target=F.M.locate(copy.levels[app.idx],o.id)
		target.role=v
		target.components=F.preset(v)
		app.commit(copy,"Comportamiento cambiado"))
	for k in o.components:
		p.number(p.bindings.get(k,{"accel":"Aceleración","gravity":"Gravedad","jumps":"Saltos","target":"Área (0 = siguiente)","duration":"Duración (s)","hits":"Impactos","reward":"Recompensa","phase":"Fase 2 (fracción)","boost":"Factor","grace":"Margen al caer","buffer":"Anticipo","keys":"Llaves"}.get(k,k)),"components",k,o.components[k],0,100000,.01 if k in ["interval","phase","grace","buffer","boost"] else 1)
	p.button("Guardar como plantilla",save_template.bind(false))
	p.button("Compartir entre proyectos",save_template.bind(true))

func save_template(share):
	if o:
		var copy=d.duplicate(true)
		var e=copy.assets[o.asset].duplicate(true)
		e.merge({"defaults":o.components.duplicate(),"label":o.label+" · plantilla","role":o.role,"w":o.w,"h":o.h},true)
		var key=F.M.uid()
		copy.assets[key]=e
		app.commit(copy,"Plantilla añadida a la biblioteca")
		if share and app.db.data.assets.has(key): Shelf.share(app,key)
