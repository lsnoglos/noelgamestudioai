extends RefCounted
const UI=preload("res://editor/ui.gd")
const C=preload("res://runtime/capsules.gd")
var app
var chosen="light"
var focused=""
var destination=0

func apply(job,key,value=null,uid=""):
	var d=app.db.data.duplicate(true)
	var index=destination if job=="reuse" else app.idx
	var a=d.levels[index]
	if not C.change(d,a,"install" if job=="reuse" else job,key,value,uid):
		return app.message("Revisa los límites. Para quitar una dependencia, elimina primero las cápsulas que la utilizan.")
	if job=="reuse" and uid:
		var source=d.levels[app.idx].capsules.filter(func(entry):return entry.uid==uid)
		if source: a.capsules[C.find(a,key)].options=source[0].get("options",{}).duplicate(true)
	if job!="reuse": focused=a.capsules.back().uid if a.capsules and job!="configure" else uid
	app.commit(d,C.spec(key).name+" · "+a.name)

func draw(p):
	app=p.app
	var keys=C.DEFINITIONS.keys().filter(func(k): return C.supports(p.d,k))
	if not chosen in keys: chosen=keys[0]
	var names=keys.map(func(k):return C.DEFINITIONS[k][0])
	var current=C.spec(chosen)
	p.section("Catálogo · "+p.a.name)
	UI.choice(p.body,names,current.name,func(v):
		chosen=keys[names.find(v)]
		p.draw())
	p.text(current.description+" · v"+str(current.version))
	if current.dependencies: p.text("Incluye "+", ".join(current.dependencies.map(func(k):return C.DEFINITIONS[k][0])))
	p.button("Instalar con dependencias",apply.bind("install",chosen),true)
	var entries=p.a.get("capsules",[])
	p.section("Instaladas · "+str(entries.size()))
	if not entries: return
	var labels=[]
	var sel=0
	for i in entries.size():
		var x=entries[i]
		if focused==x.uid: sel=i
		labels.append("%02d   %s"%[i+1,C.DEFINITIONS[x.key][0]])
	var c=entries[sel]
	UI.choice(p.body,labels,labels[sel],func(v):
		focused=entries[labels.find(v)].uid
		p.draw())
	var info=C.spec(c.key)
	var f=info.params.value
	UI.number(p.body,f.name,c.value,f.minimum,f.maximum,f.step,func(v):apply("configure",c.key,v,c.uid))
	for k in info.params:
		if k=="value": continue
		var field=info.params[k]
		UI.number(p.body,field.name,c.get("options",{}).get(k,field.default),field.minimum,field.maximum,field.step,func(v):
			var d=app.db.data.duplicate(true)
			if C.tune(d.levels[app.idx],c.key,k,v,c.uid): app.commit(d,field.name))
	var row=UI.row(p.body)
	UI.action(row,"Duplicar",apply.bind("duplicate",c.key,null,c.uid))
	UI.action(row,"Eliminar",apply.bind("remove",c.key,null,c.uid))
	p.text("La copia más reciente de cada tipo es la activa. Si la quitas, recuperas la anterior.")
	p.text("Eventos · "+", ".join(info.events))
	if p.d.levels.size()>1:
		var areas=[]
		for i in p.d.levels.size(): areas.append(str(i+1)+" · "+p.d.levels[i].name)
		destination=clampi(destination,0,areas.size()-1)
		UI.choice(p.body,areas,areas[destination],func(v):destination=areas.find(v))
		p.button("Reutilizar en esta área",apply.bind("reuse",c.key,c.value,c.uid))
