extends RefCounted
## Stateful rule interpreter per play session. Documents contain data, never expressions.
const V=preload("res://runtime/validate.gd")
const TYPES=["Introducción","Área","Jefe","Misión","Transición","Final"]
const METRICS=["puntos","salud","vidas","dinero","inventario","poderes","misiones","distancia","variable"]
const OPS=["≥","=","≤",">","<","≠"]
var variables={}
var timers={}
var fired={}
var completed={}
var next_area=-1
var cursor=-1
var messages=[]
var money=0
var distance=0.0

static func check(d,actions,sounds):
	var nodes=d.get("sequence",[])
	if not nodes is Array or nodes.size()>150: return "Máximo 150 pasos de historia"
	var ids={}
	for n in nodes:
		if not n is Dictionary or not V.string_keys(n,["id","label","next","alt","key"],240) or n.id.is_empty() or n.id in ids or not n.get("type") in TYPES: return "Paso de historia incorrecto"
		if not V.finite(n.get("area"),0,d.levels.size()-1) or int(n.area)!=n.area or not n.get("optional") is bool or not n.get("metric") in METRICS or not V.finite(n.get("target")): return "Destino o misión no válidos"
		ids[n.id]=true
	for n in nodes:
		for to in [n.next,n.alt]:
			if to and not to in ids: return "Conexión a un paso inexistente"
	for r in d.rules:
		if not r.get("once",false) is bool or not V.finite(r.get("interval",1),.1,86400): return "Intervalo inválido"
		var conditions=r.get("conditions",[])
		var extras=r.get("then",[])
		if not conditions is Array or conditions.size()>12 or not extras is Array or extras.size()>12: return "Máximo 12 condiciones y 12 acciones adicionales"
		for cond in conditions:
			if not cond is Dictionary or not cond.get("field") in METRICS or not cond.get("op") in OPS or not V.finite(cond.get("value")) or not V.string_keys(cond,["key"],64): return "Comparación incorrecta"
		for item in [r]+extras:
			if not item is Dictionary or not item.get("action") in actions or not V.finite(item.get("value")) or not item.get("key","") is String or not item.get("message","") is String or not item.get("sound","premio") in sounds: return "Acción incorrecta"
			if item.action=="mensaje" and not V.string_keys(item,["message"],512): return "Escribe un mensaje válido"
			if item.action=="sonido" and not item.get("sound") in sounds: return "Elige el sonido de la acción"
			if item.action=="transición" and (item.value<1 or item.value>d.levels.size() or item.value!=int(item.value)): return "La transición requiere el número de un área existente"
	for k in ["camera_x","camera_y"]:
		if not V.finite(d.touch.get(k,.5),.15,.85): return "Cámara fuera de los márgenes"
	for a in d.levels:
		if not a is Dictionary or not V.finite(a.get("travel",0),0,100000) or not a.get("environment","") is String: return "Ambiente o recorrido inválido"
	return ""

func read(values,metric,key):
	match metric:
		"variable": return variables.get(key,0)
		"misiones": return completed.size()
		"distancia": return distance
		"dinero": return money
	return values.get(metric,0)

func matches(c,values):
	var x=read(values,c.field,c.key)
	match c.op:
		"≥": return x>=c.value
		"≤": return x<=c.value
		"=": return x==c.value
		">": return x>c.value
		"<": return x<c.value
		_: return x!=c.value

func evaluate(d,trigger,values,dt=0.0):
	var actions=[]
	for i in d.rules.size():
		var r=d.rules[i]
		if r.event!=trigger or i in fired: continue
		if trigger=="temporizador":
			timers[i]=timers.get(i,0)+dt
			if timers[i]<r.get("interval",1.0): continue
			timers[i]=fmod(timers[i],r.get("interval",1.0))
		if values.get("inventario",0)<r.min_items or not r.get("conditions",[]).all(func(c):return matches(c,values)): continue
		if r.get("once",false): fired[i]=true
		for a in [r]+r.get("then",[]):
			var key=a.get("key","contador")
			match a.action:
				"variable": variables[key]=a.value
				"sumar": variables[key]=variables.get(key,0)+a.value
				"dinero": money=maxi(0,money+int(a.value))
				"misión": completed[key]=true
				"transición": next_area=int(a.value)-1
				_: actions.append(a)
	return actions

func resolve(d,values,fallback,starting=false):
	var seq=d.get("sequence",[])
	if not seq: return fallback
	var ids={}
	for i in seq.size(): ids[seq[i].id]=i
	var at=0
	if not starting:
		if cursor<0 or cursor>=seq.size(): return fallback
		at=destination(seq[cursor],values,ids,cursor+1)
	# Explicitly bound logic-only cycles. A loop through a playable area is allowed.
	var seen={}
	while at<seq.size() and not at in seen:
		seen[at]=true
		var n=seq[at]
		match n.type:
			"Área","Jefe":
				cursor=at
				return int(n.area)
			"Final":
				messages.append(n.label)
				return d.levels.size()
			"Misión":
				if read(values,n.metric,n.key)>=n.target:
					completed[n.id]=true
					messages.append("Misión cumplida · "+n.label)
				elif not n.optional and not n.alt:
					messages.append("Pendiente · "+n.label)
					return -1
			_: messages.append(n.label)
		at=destination(n,values,ids,at+1)
	return d.levels.size() if at>=seq.size() else -1

func destination(n,values,ids,next):
	if n.alt and read(values,n.metric,n.key)<n.target: return ids[n.alt]
	return ids.get(n.next,next)
