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
	"boost":["Turbo","Tres impulsos antes de recargar. Las mejoras acortan la espera.","Recarga base (s)",2,90,18,.5,["drive"],["escape","audio"],["turbo","turbo listo"],"Carreras"],
	"energy":["Energía","Consumo por distancia. A cero termina la partida.","Autonomía (%)",50,200,90,1,["drive"],["indicador"],["agotamiento","recuperación"],"Carreras"],
	"shop":["Comercio","Seis productos con precio y recuperación editables.","Precios ×",.1,5,1,.05,["energy"],["saldo","menú"],["compra","saldo insuficiente"],"Carreras"],
	"sequence":["Cinemática","Tiempo del descenso y entrada en la visita.","Duración (s)",2,10,4.6,.1,["drive"],["cámara","conductor"],["entrada local","regreso"],"Carreras"],
	"stops":["Restaurantes","Bahías a la derecha. La longitud y autonomía limitan la cantidad.","Paradas",1,16,3,1,["shop","sequence"],["fachada","barra","mapa"],["estacionado","salida local"],"Carreras"],
	"walkers":["Peatones","Civiles en aceras y cruces con aviso.","Multa ($)",0,10000,300,1,["traffic"],["civil animado"],["cruce","peatón"],"Carreras"],
	"dust":["Partículas de suelo","Polvo o agua al despegar y aterrizar.","Intensidad",.1,2,1,.1,["drive"],["partículas"],["salto","caída"],"Carreras"],
	"fps":["Primera persona","Cámara y apuntado libre en proyectos 3D a pie.","Campo de visión (°)",60,105,85,1,["motion"],["camera"],["inicio"],"Aventura"],
	"arsenal":["Armas de energía","Tres armas ficticias, cargadores independientes y recarga.","Capacidad",6,60,24,1,["fps"],["arma","munición"],["inicio"],"Aventura"],
	"shield":["Escudo regenerativo","Absorbe daño antes de la salud y se recupera después de una pausa.","Escudo máximo",10,250,100,1,["fps"],["indicador"],["daño"],"Aventura"],
	"pulse_fx":["Efectos de disparo","Pulsos de energía, destello, partículas, iluminación y retroceso visual.","Intensidad",.2,2,1,.1,["arsenal"],["partículas","luz","audio"],["inicio"],"Aventura"],
	"arena":["Arena multijugador","Reglas de combate por equipos o todos contra todos, con reaparición.","Duración (s)",60,3600,300,1,["shield","pulse_fx"],["red local","puntuación"],["inicio"],"Aventura"],
	"combat":["Combate","Daño de los enemigos a pie","Daño ×",.1,3,1,.1,["motion"],["enemigo"],["daño","eliminar"],"Aventura"]
}

# Extra fields travel with a specific instance, including copies and area reuse.
const OPTIONS={
	"arena":{"teams":["Equipos (0=no, 1=sí)",0,1,1,1],"respawn":["Reaparición (s)",2,15,5,.5],"score":["Bajas para ganar",5,100,15,1]},
	"arsenal":{"reload":["Recarga (s)",.5,5,1.4,.1],"interval":["Intervalo (s)",.1,1,.18,.01],"power":["Daño de juego",5,80,24,1]},
	"shield":{"delay":["Espera sin impactos (s)",1,15,4,.5],"rate":["Recuperación/s",5,60,20,1]},
	"boost":{"duration":["Impulso (s)",1,10,3,.1],"extra":["Aumento (km/h)",10,140,54,1]},
	"walkers":{"crossing":["Cruces (%)",0,100,30,1]},
	"shop":{
		"water":["Agua · $",0,10000,10,1],"water_gain":["Agua · %",1,100,10,1],
		"drink":["Bebida · $",0,10000,25,1],"drink_gain":["Bebida · %",1,100,20,1],
		"sandwich":["Sándwich · $",0,10000,45,1],"sandwich_gain":["Sándwich · %",1,100,30,1],
		"burger":["Hamburguesa · $",0,10000,75,1],"burger_gain":["Hamburguesa · %",1,100,50,1],
		"pizza":["Pizza · $",0,10000,95,1],"pizza_gain":["Pizza · %",1,100,75,1],
		"lunch":["Almuerzo · $",0,10000,120,1],"lunch_gain":["Almuerzo · %",1,100,100,1]}
}

static func option(a,key,k):
	var idx=find(a,key)
	var fallback=OPTIONS[key][k][3]
	return fallback if idx<0 else a.capsules[idx].get("options",{}).get(k,fallback)

static func allowed(key,k,v):
	if not k is String or not k in OPTIONS.get(key,{}): return false
	var f=OPTIONS[key][k]
	return V.finite(v,f[1],f[2]) and (f[4]!=1 or int(v)==v)

static func tune(a,key,k,v,uid=""):
	if not allowed(key,k,v): return false
	var idx=find(a,key) if not uid else a.get("capsules",[]).map(func(c):return c.uid).find(uid)
	if idx<0 or a.capsules[idx].key!=key: return false
	var c=a.capsules[idx]
	if not c.has("options"): c.options={}
	c.options[k]=v
	return true

static func spec(key):
	var t=DEFINITIONS[key]
	var info={"id":key,"version":1,"name":t[0],"description":t[1],"params":{"value":{"type":"integer" if t[6]==1 else "number","name":t[2],"minimum":t[3],"maximum":t[4],"default":t[5],"step":t[6]}},"dependencies":t[7],"resources":t[8],"events":t[9],"compatibility":t[10],"requirements":["Godot 4.7",t[10]],"operations":OPS}
	for k in OPTIONS.get(key,{}):
		var f=OPTIONS[key][k]
		info.params[k]={"type":"integer" if f[4]==1 else "number","name":f[0],"minimum":f[1],"maximum":f[2],"default":f[3],"step":f[4]}
	return info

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
		if not entry is Dictionary or entry.size()!=(5 if entry.has("options") else 4) or not V.string_keys(entry,["key","uid"],32) or not supports(d,entry.key) or entry.get("version")!=1: return "Cápsula desconocida o incompatible"
		if entry.uid.length()!=16 or not entry.uid.is_valid_hex_number(false) or entry.uid in ids or not valid(entry.key,entry.get("value")): return "Parámetros de cápsula incorrectos"
		var extra=entry.get("options",{})
		if not extra is Dictionary: return "Opciones de cápsula incorrectas"
		for k in extra:
			if not allowed(entry.key,k,extra[k]): return "Parámetro adicional fuera de rango"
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
			var c=a.capsules[pos].duplicate(true)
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
