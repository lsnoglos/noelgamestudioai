extends RefCounted
const UI=preload("res://editor/ui.gd")
const F=preload("res://editor/platforms.gd")
const M=preload("res://runtime/model.gd")
const TYPES=["Jugador","Enemigo","Jefe","Aliado","NPC","Animal"]

static func kind(o):
	if o.role=="jugador": return "Jugador"
	if o.role=="jefe": return "Jefe"
	if o.role in F.V.ENEMIES or o.role=="enemigo": return o.get("kind","Enemigo")
	return o.get("kind","")

static func edit(app,role,all):
	var d=app.db.data.duplicate(true)
	var source=app.obj()
	if not source: return
	var count=0
	for a in d.levels:
		for o in a.objects:
			if o.id!=source.id and (not all or o.asset!=source.asset): continue
			if o.locked or (app.flat and a.layers.any(func(l):return l.id==o.layer and l.locked)): continue
			if all:
				for key in ["components","role","tint","animations","w","h"]:
					if key in source: o[key]=source[key].duplicate(true) if source[key] is Dictionary else source[key]
			var behavior="adorno"
			if role=="Jugador": behavior="jugador"
			if role in ["Enemigo","Jefe"]:
				behavior="enemigo"
				if app.flat: behavior="jefe" if role=="Jefe" else (o.role if o.role in F.V.ENEMIES and o.role!="jefe" else "patrulla")
			if o.role!=behavior:
				if app.flat:
					o.role=behavior
					o.components=F.preset(behavior)
				else:
					M.set_role(o,behavior)
					if role=="Jefe": o.components.hp=300
			o.kind=role
			count+=1
	app.commit(d,"%d personajes actualizados"%count)

static func draw(p):
	var app=p.app
	var d=p.d
	var o=p.o
	p.section("Reparto por área")
	var list=ItemList.new()
	list.custom_minimum_size.y=174
	list.fixed_icon_size=Vector2i(30,30)
	list.add_theme_font_size_override("font_size",12)
	p.body.add_child(list)
	var refs=[]
	for i in d.levels.size():
		var a=d.levels[i]
		for item in a.objects:
			var role=kind(item)
			if not role: continue
			var icon=app.stage.art.icon(d.assets[item.asset]) if app.flat else app.thumbnails.get(item.asset)
			list.add_item("%s · %s · %s"%[i+1,item.label,role],icon)
			list.set_item_tooltip(refs.size(),a.name+" · "+item.role+" · "+item.asset)
			if item.id==app.selected: list.select(refs.size())
			refs.append([i,item.id])
	list.item_selected.connect(func(row):
		var ref=refs[row]
		if app.idx!=ref[0]: app.switch_level(ref[0])
		app.select(ref[1])
		app.center_on())
	p.button("Crear o importar PNG" if app.flat else "Importar personaje GLB",app.characters if app.flat else app.import_dialog)
	var keys=d.assets.keys().filter(func(k):return d.assets[k].role in F.V.ENEMIES+["jugador","enemigo"])
	if keys:
		var names=keys.map(func(k):return d.assets[k].label)
		var pick=UI.choice(p.body,names,names[0],func(_v):pass)
		p.button("+ Instancia en esta área",func():
			var key=keys[pick.selected]
			if app.flat:
				app.stage.manual_layer=false
				app.stage.set_tool("Seleccionar")
				app.stage.pending=key
				app.message("Haz clic en el lienzo para colocar el personaje")
			else: app.place(key,app.stage.focus))
	if not o or not kind(o): return false
	p.section(o.label+" · "+o.role)
	UI.choice(p.body,TYPES,kind(o),func(v):edit(app,v,false))
	var h=UI.row(p.body)
	UI.action(h,"Duplicar",app.duplicate_selected)
	UI.action(h,"Eliminar",app.delete_selected)
	p.button("Aplicar a todas las instancias",func():app.confirm("¿Copiar comportamiento, tamaño y apariencia a las instancias de esta plantilla?",func():edit(app,kind(o),true)))
	if app.flat:
		p.button("Editar animaciones en Studio",func():
			app.characters()
			app.get_child(-1).from_template(o.asset))
	else: p.button("Asignar animaciones",app.navigate.bind("Animaciones"))
	return true
