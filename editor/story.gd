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

func areas(panel):
	app=panel.app
	p.section("Nueva área")
	var flat=app.flat
	if not draft: draft={"width":4096 if flat else 200,"height":720 if flat else 200,"travel":0,"environment":"Exterior","theme":"Vacía"}
	var themes=["Vacía","Básico","Bosque","Fortaleza"] if flat else ["Vacía","Bosque","Camino"]
	UI.choice(p.body,themes,draft.theme,func(v):draft.theme=v)
	var unit="px" if flat else "m"
	UI.number(p.body,"Ancho · "+unit,draft.width,256 if flat else 10,100000 if flat else 2000,1,func(v):draft.width=v)
	UI.number(p.body,("Alto" if flat else "Fondo")+" · "+unit,draft.height,256 if flat else 10,50000 if flat else 2000,1,func(v):draft.height=v)
	UI.number(p.body,"Recorrido · "+unit,draft.travel,0,100000,1,func(v):draft.travel=v)
	UI.choice(p.body,["Exterior","Noche","Interior","Desierto"],draft.environment,func(v):draft.environment=v)
	p.button("Crear área",create_area,true)

func create_area():
	var copy=p.d.duplicate(true)
	var i=copy.levels.size()
	var a=F.area("Área "+str(i+1),draft.width,draft.height,p.a.grid) if app.flat else M.level("Área "+str(i+1))
	copy.levels.append(a)
	if app.flat:
		if draft.theme!="Vacía":
			if draft.width<1280 or draft.height<650: return app.message("La plantilla requiere al menos 1280 × 650 px")
			F.build(copy,i,draft.theme)
	else:
		a.width=draft.width
		a.depth=draft.height
		if draft.theme!="Vacía":
			a.road=true
			for pair in [["knight",0,0],["arco",0,-a.depth*.4]]:
				if not copy.assets.has(pair[0]): return app.message("La plantilla necesita el caballero y el portal")
				a.objects.append(M.instance(pair[0],copy.assets[pair[0]],pair[1],pair[2]))
			if draft.theme=="Bosque" and copy.assets.has("cedro"):
				for j in 12: a.objects.append(M.instance("cedro",copy.assets.cedro,(1 if j%2 else -1)*a.width*.31,(j-6)*a.depth/14))
	a.environment=draft.environment
	a.travel=draft.travel
	if a.environment!="Exterior": a.ground={"Noche":"#152344","Interior":"#4c405b","Desierto":"#e5c485"}[a.environment]
	if not app.flat and a.environment=="Noche": a.sun=.24
	app.commit(copy,"Área y ambiente creados")
	if app.db.data.levels.size()>i: app.switch_level(i)
