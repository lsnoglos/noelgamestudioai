extends RefCounted
## Short read-only projections of the project's registries. No paths or executable code.
const M=preload("res://runtime/model.gd")
static func lookup(d,tools,query,limit=16):
	var q=query.to_lower()
	var words=q.replace(","," ").replace("."," ").split(" ",false)
	var ranked=[]
	var concepts=preload("res://editor/asset_plan.gd")
	for k in d.assets:
		var e=d.assets[k]
		var tags=(k+" "+e.label+" "+e.role+" "+e.get("tags","")).to_lower()
		var score=concepts.score(q,tags)*2 if d.get("mode")=="3D" else 0
		for term in words:
			if term.length()<3: continue
			if term==k or term==e.label.to_lower(): score+=12
			elif term in tags: score+=4
			elif term.trim_suffix("s").trim_suffix("e") in tags: score+=1
		if score>0 or ranked.size()<limit: ranked.append([score,k])
	ranked.sort_custom(func(a,b):return a[0]>b[0])
	var assets={}
	for pair in ranked.slice(0,limit):
		var k=pair[1]
		var e=d.assets[k]
		var row=[e.label,e.role,e.get("tags","").left(55)]
		if e.has("w"): row.append([e.w,e.h])
		if e.get("clips"): row.append(e.clips.keys().slice(0,8))
		assets[k]=row
	var items={}
	for name in tools:
		if name.begins_with("race.") and not d.has("racing"): continue
		var spec=tools[name]
		if Array(words).any(func(w):return w.length()>3 and (w in name or w in spec.description.to_lower())):
			items[name]=spec.description
	var features={}
	if d.get("mode")=="3D":
		var bank=preload("res://editor/asset_bank.gd")
		var saved=bank.folder_entries("user://asset_studio/versions",query,4)
		if saved:
			features["Asset Studio · importar antes de colocar"]=saved.map(func(row):return [str(row.record.label).left(60),row.record.kind])
		var kit=preload("res://runtime/arsenal.gd")
		var matches=kit.search(q)
		if matches.size(): features["diseños Blender · generar antes de usar"]=matches
		if "zombi" in q or "apocal" in q or "fin del mundo" in q:
			features["referencia León Ceniza"]={"lento":"escupida a distancia","rápido":"agarre y secuencia","plasma":"quemadura","electroshot":"aturdir","suministros":"recoger para recuperar salud o munición","alcance":"mecánicas de la demo, no son comandos del editor"}
	if "audio" in q or "sonido" in q or "música" in q: features.audio=M.SOUNDS
	if "control" in q or "tecla" in q: features.controls=d.keys
	if "evento" in q or "regla" in q: features.events=[M.triggers(d),M.ACTIONS]
	if "menú" in q or "menu" in q: features.menu=d.menu.keys()
	if "export" in q or "apk" in q: features.export=["Windows","Android ARM64","Web"]
	if d.get("mode")=="3D":
		var c=preload("res://runtime/capsules.gd")
		features.capsules={}
		var relevant=preload("res://ai/composer.gd").relevant(d,query)
		if d.has("racing"):
			var terms=preload("res://ai/route_plan.gd").TERMS
			for id in terms:
				if id in q or terms[id].any(func(t):return t in q): relevant.append(id)
		for k in relevant:
			var spec=c.spec(k)
			features.capsules[k]=[spec.description,spec.params if k in c.OPTIONS else spec.params.value,spec.dependencies]
	if d.has("racing"):
		features.templates=preload("res://runtime/drive.gd").BIOMES
		if "multijugador" in q or "lan" in words or "red local" in q:
			features.lan=d.get("lan",preload("res://runtime/lan_config.gd").DEFAULT)
		features.vehicles=d.racing.traffic
		features.upgrades=preload("res://runtime/drive.gd").PARTS
	elif d.get("mode")=="2D": features.templates=["Vacía","Básico","Bosque","Fortaleza"]
	return {"assets":assets,"matches":items,"features":features}

static func inspect_project(d,index,selection,tools,request):
	var result=lookup(d,tools,request)
	var a=d.levels[index]
	result.scene=[a.name,a.width,a.get("height",a.get("depth"))]
	result.objects=[]
	for o in a.objects:
		if o.id==selection or result.objects.size()<6 and o.role in ["jugador","enemigo","jefe","salida","patrulla"]:
			result.objects.append([o.id,o.asset,o.role,o.components,o.get("animations",{}).keys()])
	result.recent=d.memory.slice(-2)
	return result
