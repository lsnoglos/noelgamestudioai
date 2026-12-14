extends RefCounted
## Data-only registry. A project selects a known implementation, never a script.
const V=preload("res://runtime/validate.gd")
const OPS=["install","configure","duplicate","remove"]
const DEFINITIONS={
	"light":["Iluminación","Hora solar y cielo panorámico","Hora",0,24,15,.25,[],["sky"],["entrada"],"3D"],
	"reflections":["Reflejos","Energía del entorno reflejado","Intensidad",0,2,1,.05,["light"],["sky"],["entrada"],"3D"],
	"surface":["Material PBR","Rugosidad del camino con relieve y oclusión","Rugosidad",.04,1,.7,.02,[],["asphalt"],["entrada"],"3D"],
	"wet":["Pavimento mojado","Charcos y brillo sobre la vía","Humedad",0,1,.86,.05,["surface","reflections"],["asphalt"],["entrada"],"3D"],
	"ambience":["Ambiente","Volumen del ambiente sonoro local","Ganancia",0,1,.5,.05,[],["audio"],["entrada","salida"],"3D"],
	"rain":["Lluvia","Precipitación, sonido y humedad","Intensidad",.05,1,.76,.05,["wet","ambience"],["gotas"],["entrada","salida"],"3D"],
	"fog":["Niebla","Perspectiva atmosférica","Densidad",0,.06,.008,.001,["light"],[],["entrada"],"3D"],
	"cycle":["Día y noche","Tiempo de un día completo","Segundos",20,3600,180,1,["light"],["sky"],["entrada"],"3D"],
	"water":["Agua","Olas transparentes en costa o río","Oleaje",.05,2,.86,.05,["reflections"],["agua"],["entrada"],"3D"],
	"city":["Ciudad","Edificios y alumbrado a los lados de la vía","Manzanas",1,14,7,1,["light","surface"],["hotel","tower","lamp"],["entrada"],"3D"],
	"forest":["Arboleda","Distribución de árboles en los márgenes","Árboles",1,60,16,1,[],["cedro","roble"],["entrada"],"3D"],
	"camera":["Cámara","Ángulo de visión durante la partida","Grados",45,100,79,1,[],[],["inicio"],"3D"],
	"drive":["Conducción","Respuesta de dirección del vehículo","Manejo ×",.5,1.6,1,.05,[],["jugador"],["inicio","colisión"],"Carreras"],
	"traffic":["Tráfico","Multiplicador sobre la densidad del circuito","Flujo ×",.25,3,1,.05,["drive"],["tráfico"],["adelantar","colisión"],"Carreras"],
	"garage":["Taller","Coste de mejoras de esta pista","Coste ×",.25,4,1,.05,["drive"],["vehículo"],["adelantar"],"Carreras"],
	"motion":["Movimiento","Velocidad de los protagonistas a pie","Velocidad ×",.4,2,1,.05,[],["jugador"],["inicio"],"Aventura"],
	"combat":["Combate","Daño de los enemigos a pie","Daño ×",.1,3,1,.1,["motion"],["enemigo"],["daño","eliminar"],"Aventura"]
}

static func spec(key):
	var t=DEFINITIONS[key]
	return {"id":key,"version":1,"name":t[0],"description":t[1],"params":{"value":{"type":"integer" if t[6]==1 else "number","name":t[2],"minimum":t[3],"maximum":t[4],"default":t[5],"step":t[6]}},"dependencies":t[7],"resources":t[8],"events":t[9],"compatibility":t[10],"requirements":["Godot 4.7",t[10]],"operations":OPS}

static func supports(d,key):
	if not key is String or not key in DEFINITIONS or d.get("mode","3D")!="3D": return false
	var kind=DEFINITIONS[key][10]
	return kind=="3D" or d.has("racing")==(kind=="Carreras")

static func find(a,key):
	for i in range(a.get("capsules",[]).size()-1,-1,-1):
		if a.capsules[i].key==key: return i
	return -1

static func read(a,key,fallback=null):
	var i=find(a,key)
	return a.capsules[i].value if i>=0 else fallback

static func valid(key,value):
	var t=DEFINITIONS[key]
	return V.finite(value,t[3],t[4]) and (t[6]!=1 or value==int(value))

static func check(d,a):
	var list=a.get("capsules",[])
	if not list is Array or list.size()>64: return "Máximo 64 cápsulas por área"
	var ids={}
	var ready={}
	for entry in list:
		if not entry is Dictionary or entry.size()!=4 or not V.string_keys(entry,["key","uid"],32) or not supports(d,entry.key) or entry.get("version")!=1: return "Cápsula desconocida o incompatible"
		if entry.uid.length()!=16 or not entry.uid.is_valid_hex_number(false) or entry.uid in ids or not valid(entry.key,entry.get("value")): return "Parámetros de cápsula incorrectos"
		for dep in DEFINITIONS[entry.key][7]:
			if not dep in ready: return "Se necesita "+DEFINITIONS[dep][0]+" antes de "+DEFINITIONS[entry.key][0]
		ids[entry.uid]=true
		ready[entry.key]=true
	return ""

static func install(d,a,key,v=null):
	if not supports(d,key): return false
	var t=DEFINITIONS[key]
	if v!=null and not valid(key,v): return false
	if not a.has("capsules"): a.capsules=[]
	for dep in t[7]:
		if not install(d,a,dep): return false
	var pos=find(a,key)
	if pos>=0:
		if v==null or a.capsules[pos].value==v: return true
		a.capsules[pos].value=v
	else:
		if a.capsules.size()>=64: return false
		a.capsules.append({"uid":Crypto.new().generate_random_bytes(8).hex_encode(),"key":key,"version":1,"value":t[5] if v==null else v})
	if key in ["city","forest"]: populate(d,a,key)
	return true

static func change(d,a,op,key,v=null,uid=""):
	if not supports(d,key) or not op in OPS: return false
	if op=="install": return install(d,a,key,v)
	var pos=find(a,key)
	if uid: pos=a.get("capsules",[]).map(func(c):return c.uid).find(uid)
	if pos<0 or a.capsules[pos].key!=key: return false
	match op:
		"configure":
			if not valid(key,v): return false
			a.capsules[pos].value=v
		"duplicate":
			var c=a.capsules[pos].duplicate()
			c.uid=Crypto.new().generate_random_bytes(8).hex_encode()
			a.capsules.append(c)
		"remove": a.capsules.remove_at(pos)
	if key in ["city","forest"] and op!="duplicate": populate(d,a,key)
	return check(d,a)==""

## Materialize editable instances on changes. Runtime reads the saved layout only.
static func populate(d,a,key):
	var m=load("res://runtime/model.gd")
	var n=int(read(a,key,0))
	if key=="city" and a.has("course"):
		if n>0 and a.course.biome!="Ciudad":
			a.before_city=a.course.biome
			a.course.biome="Ciudad"
		elif n==0 and a.get("before_city") in ["Campo","Costa","Volcanes"]:
			a.course.biome=a.before_city
			a.erase("before_city")
	a.objects=a.objects.filter(func(o):return o.get("generator","")!=key or o.locked)
	if n==0: return
	var catalog=m.read("res://assets/avenue.json")
	var built=a.objects.any(func(o):return o.role=="edificio" and o.get("asset") in ["hotel","tower"])
	var dz=a.depth/n
	for i in n:
		var z=round(((i+.5)*dz-a.depth/2)*1000)/1000.0
		for side in [-1,1]:
			if key=="forest" and side!=(1 if i%2 else -1): continue
			var layout={}
			if key=="forest": layout["cedro" if i%3 else "roble"]=a.road_width*.5+3+i%4
			else:
				layout["tower" if i%3 else "hotel"]=a.road_width*.5+(22 if built else 9)
				if not built: layout["lamp"]=a.road_width*.5+1.9
			for kind in layout:
				var asset=kind
				if asset in d.assets and d.assets[asset].sha256!=catalog[kind].sha256: asset="avenue_"+kind
				if not asset in d.assets: d.assets[asset]=catalog[kind].duplicate(true)
				var x=a.road_x+side*minf(layout[kind],a.width*.45)
				var obj=m.instance(asset,d.assets[asset],x,z)
				obj.generator=key
				obj.angle=(0 if side<0 else 180) if kind=="lamp" else -90*side
				if kind in ["tower","hotel"]:
					obj.scale=round(minf(dz/14.0,1.18+(i%3)*.14 if built else .92)*1000)/1000.0
				if obj.scale>=.05: a.objects.append(obj)
