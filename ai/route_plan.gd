extends RefCounted
## A short grammar retrieved for driving areas. Only registered fields can cross the boundary.
const J=preload("res://runtime/journey.gd")
const C=J.C
const TERMS={"boost":["turbo","impulso temporal"],"energy":["energía","energia","autonom","desgaste"],"shop":["comercio","comida","alimento","menú"],"stops":["restauran","bahía"],"sequence":["cinemática","cinematica"],"walkers":["peat","civil","multa","penaliza"],"dust":["polvo","partícul","particul"]}
const NUM={"recarga":["boost","value"],"duración del turbo":["boost","duration"],"aumento":["boost","extra"],"autonomía":["energy","value"],"desgaste":["energy","value"],"multa":["walkers","value"],"cruces":["walkers","crossing"],"restaurantes":["stops","value"],"duración de la visita":["sequence","value"],"polvo":["dust","value"],"multiplicador":["shop","value"]}
static func compact(d,prompt,scoped):
	var q=prompt.to_lower().replace("penalización","multa").replace("autonomia","autonomía").replace("sandwich","sándwich")
	if not d.has("racing") or "game.rule" in q or "capsule." in q or "elimina" in q or "quita" in q: return {}
	var fields={}
	var choices={}
	var links={}
	var scope="all" if not scoped and ("todos los circuitos" in q or "todas las áreas" in q or "cada circuito" in q) else "here"
	var adjust=RegEx.create_from_string("[0-9]").search(q)!=null
	if adjust:
		for term in NUM:
			if term in q: links[term]=NUM[term]
		for i in J.ITEMS.size():
			var term=J.ITEMS[i].to_lower().get_slice(" ",0)
			if term in q and (term!="agua" or "precio" in q or "cuest" in q or "menú" in q):
				var gain="recupera" in q and not "precio" in q
				links[term]=["shop",J.IDS[i]+("_gain" if gain else "")]
	for term in links:
		var ref=links[term]
		var param=C.spec(ref[0]).params[ref[1]]
		fields[term]={"type":param.type,"minimum":param.minimum,"maximum":param.maximum}
		choices[term]=[param.name,param.minimum,param.maximum]
	var guide="Devuelve JSON con las cifras pedidas en sus unidades. Autonomía es el porcentaje de circuito por barra. Campos y límites "
	if not fields:
		for k in TERMS:
			if TERMS[k].any(func(t):return t in q): choices[k]=C.spec(k).name
		if not choices: return {}
		guide="Selecciona por ID las cápsulas solicitadas sin repetirlas. Las dependencias son automáticas. Devuelve JSON con la lista instalar. Catálogo "
		fields.instalar={"type":"array","items":{"enum":choices.keys()},"minItems":1,"maxItems":choices.size()}
	return {"guide":guide+JSON.stringify(choices),"schema":{"type":"object","properties":fields,"required":fields.keys(),"additionalProperties":false},"decode":expand.bind(scope,links)}

static func expand(data,scope,links):
	var ops=[]
	if data.has("instalar"): ops.append({"tool":"route.install","keys":data.instalar,"scope":scope})
	for key in data:
		if links.has(key):
			var ref=links[key]
			ops.append({"tool":"route.set","key":ref[0],"field":ref[1],"value":data[key],"scope":scope})
	return {"ops":ops}

static func apply(d,a,p,_o):
	var keys=p.get("keys",[p.get("key")])
	if not keys: return false
	var visited={}
	for k in keys:
		if k in visited or not k in J.PACK: return false
		visited[k]=true
		for target in (d.levels if p.scope=="all" else [a]):
			if not C.install(d,target,k,p.value if p.get("field")=="value" else null): return false
			if p.has("field") and p.field!="value" and not C.tune(target,k,p.field,p.value): return false
	return true
