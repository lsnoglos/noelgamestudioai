extends RefCounted
const M=preload("res://runtime/model.gd")
const UI=preload("res://editor/ui.gd")
const Flow=preload("res://runtime/progression.gd")
var app
var p:
	get: return app.panel
var index=0

func change(group,pos,key,value):
	var copy=p.d.duplicate(true)
	var r=copy.rules[index]
	if group:
		if not r.has(group): r[group]=[]
		if key=="add": r[group].append(value)
		elif key=="remove": r[group].remove_at(pos)
		else: r[group][pos][key]=value
	else: r[key]=value
	if key=="action" and value=="transición":
		var ref=r[group][pos] if group else r
		ref.value=1
	p.app.commit(copy,"Regla actualizada",false)

func draw(panel):
	app=panel.app
	p.text("Evento → condiciones → acciones en orden")
	p.button("+ Nueva regla",func():
		var copy=p.d.duplicate(true)
		index=copy.rules.size()
		copy.rules.append(M.rule("inicio","puntos",5))
		p.app.commit(copy,"Regla añadida",false),true)
	if not p.d.rules: return
	index=clampi(index,0,p.d.rules.size()-1)
	var labels=[]
	for i in p.d.rules.size():
		var rule=p.d.rules[i]
		labels.append("%02d  %s → %s"%[i+1,rule.event,rule.action])
	UI.choice(p.body,labels,labels[index],func(v):
		index=labels.find(v)
		p.draw())
	var r=p.d.rules[index]
	p.section("Cuando ocurra")
	UI.choice(p.body,M.triggers(p.d),r.event,func(v):change("",0,"event",v))
	UI.check(p.body,"Una sola vez",r.get("once",false),func(v):change("",0,"once",v))
	if r.event=="temporizador": UI.number(p.body,"Cada (s)",r.get("interval",1),.1,86400,.1,func(v):change("",0,"interval",v))
	p.section("Si se cumplen todas")
	UI.number(p.body,"Inventario ≥",r.min_items,0,10000,1,func(v):change("",0,"min_items",v))
	for i in r.get("conditions",[]).size():
		var c=r.conditions[i]
		var h=UI.row(p.body)
		UI.choice(h,Flow.METRICS,c.field,func(v):change("conditions",i,"field",v))
		UI.choice(h,Flow.OPS,c.op,func(v):change("conditions",i,"op",v))
		if c.field=="variable": UI.field(p.body,c.key,func(v):change("conditions",i,"key",v.left(64)))
		UI.number(p.body,"Comparar",c.value,-100000,100000,1,func(v):change("conditions",i,"value",v))
		p.button("Quitar condición",change.bind("conditions",i,"remove",0))
	p.button("+ Condición",change.bind("conditions",0,"add",{"field":"vidas","op":"≥","value":1,"key":"contador"}))
	p.section("Entonces")
	action(r,"",0)
	for i in r.get("then",[]).size():
		action(r.then[i],"then",i)
		p.button("Quitar acción",change.bind("then",i,"remove",0))
	p.button("+ Encadenar acción",change.bind("then",0,"add",{"action":"puntos","value":10,"key":"contador","message":"","sound":"premio"}))
	p.button("Eliminar regla",func():p.change_rule(index,"",0))

func action(r,group,i):
	UI.choice(p.body,M.ACTIONS,r.action,func(v):change(group,i,"action",v))
	if r.action in ["variable","sumar","misión"]:
		p.text("Nombre de variable o misión")
		UI.field(p.body,r.get("key","contador"),func(v):change(group,i,"key",v.left(64)))
	if r.action=="mensaje": UI.field(p.body,r.message,func(v):change(group,i,"message",v))
	elif r.action=="sonido": UI.choice(p.body,M.SOUNDS,r.sound,func(v):change(group,i,"sound",v))
	elif r.action!="misión":
		var to=r.action=="transición"
		UI.number(p.body,"Área (desde 1)" if to else "Valor",r.value,1 if to else -100000,p.d.levels.size() if to else 100000,1,func(v):change(group,i,"value",v))
