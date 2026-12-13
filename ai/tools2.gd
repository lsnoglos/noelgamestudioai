extends "res://ai/tools.gd"
## Shared transaction validator, with a 2D-only registry and compact scene retrieval.
const F=preload("res://editor/platforms.gd")
func _init():
	super()
	for key in ["objects.create","objects.move","objects.resize","world.resize","world.create_road","world.create_river"]: tools.erase(key)
	var num={"type":"number"}
	var txt={"type":"string"}
	var area={"type":"integer","minimum":1,"maximum":100}
	register("area.build","Construye un área vacía o nueva con plantilla, jugador, plataformas, monedas y salida",{"area":area,"theme":{"enum":["Bosque","Fortaleza","Básico","Vacía"]},"items":{"type":"array","items":{"enum":["shield","heart","life","magic","double","wings","boots","spikes","saw","lava","bat","frog","sentinel","boss","moving","spring","flag"]},"maxItems":10}},build_area)
	register("sprite.place","Coloca un recurso por clave en píxeles",{"area":area,"asset":txt,"x":num,"y":num},place)
	register("tiles.paint","Dibuja una fila de mosaicos",{"area":area,"asset":txt,"x":num,"y":num,"count":num},tiles)
	register("layer.add","Añade una capa visual",{"area":area,"name":txt,"parallax":num},layer)
	register("layer.set","Ajusta una capa por nombre",{"area":area,"name":txt,"key":{"enum":["parallax","speed","opacity","repeat"]},"value":num},configure_layer)
	register("objects.move","Traslada una instancia",{"id":txt,"x":num,"y":num},translate)
	register("behavior.assign","Cambia la lógica sin cambiar el sprite",{"id":txt,"role":{"enum":F.V.ROLES}},behavior)
	register("game.lives","Vidas iniciales en todas las dificultades",{"value":num},lives)
	register("game.health","Salud inicial",{"value":num},lives)
	register("game.growth","Incremento de dificultad entre rondas, 0 a 1",{"value":num},growth)
	register("music.assign","Pista de área",{"area":area,"track":{"enum":["ambiente","fortaleza","jefe"]}},track)
	for k in tools:
		tools[k].mode="2D"
		tools[k].requires=["project","assets"] if tools[k].params.has("asset") else ["project"]

func context(d,index,selection):
	var areas=[]
	for i in d.levels.size():
		var a=d.levels[i]
		var landmarks=[]
		for o in a.objects:
			if o.id==selection or o.role in ["jugador","salida","jefe","bandera","llave","puerta"]:
				landmarks.append([o.id,o.role,o.x,o.y])
		areas.append([i+1,a.name,a.width,a.height,a.objects.size(),landmarks.slice(0,10)])
	var choices={}
	for k in d.assets: choices[k]=d.assets[k].role
	var hints={}
	for k in tools: hints[k]=tools[k].params.keys()
	return {"areas":areas.slice(0,8),"actual":index+1,"selected":selection,"assets":choices,"layers":d.levels[index].layers.map(func(l):return l.name),"tools":hints,"recent":d.memory.slice(-2),"goal":d.goal.left(240),"lives":d.difficulties[mini(1,d.difficulties.size()-1)].lives}

func schema(d,prompt=""):
	var terms=prompt.to_lower()
	var requested=[]
	var lookup={"area.build":["crea un juego","crea un videojuego","construye","nueva área","nuevo nivel","crea un área"],"game.lives":["vidas","vida inicial"],"game.health":["salud inicial"],"game.growth":["ronda","progresi","mayor dificultad"],"sprite.place":["añade","coloca","enemig","agrega","moneda","pon ","escudo","monstruo","trampa"],"tiles.paint":["pinta","mosaicos"],"layer.add":["nueva capa","crea una capa"],"layer.set":["parallax"],"music.assign":["música"],"objects.move":["mueve","traslada"],"objects.delete":["elimina","borra"],"objects.configure":["velocidad","daño"],"game.rule":["regla","evento"],"game.story":["historia"],"game.objective":["objetivo"]}
	for k in lookup:
		if lookup[k].any(func(w):return terms.contains(w)): requested.append(k)
	if "area.build" in requested:
		requested.erase("sprite.place")
		requested.erase("music.assign")
	var options=[]
	for k in tools:
		if requested and k not in requested: continue
		var fields={"tool":{"const":k}}
		fields.merge(tools[k].params)
		if fields.has("asset"): fields.asset={"enum":d.assets.keys().slice(0,256)}
		options.append({"type":"object","properties":fields,"required":fields.keys(),"additionalProperties":false})
	return {"type":"object","properties":{"ops":{"type":"array","minItems":1,"maxItems":12,"items":{"oneOf":options}}},"required":["ops"],"additionalProperties":false}

func get_area(d,p):
	return d.levels[int(p.area)-1] if p.area>=1 and p.area<=d.levels.size() else null

func build_area(d,_a,p,_o):
	if p.area==d.levels.size()+1: d.levels.append(F.area(p.theme))
	var a=get_area(d,p)
	if not a or a.objects or a.width<1280 or a.height<720: return false
	a.name=p.theme
	if p.theme!="Vacía":
		for k in ["yellow","platform","wood","grass","stone","dirt","bricks","coin","slime","fire","exit","sky","trees","cloud","bird","hills","chain","torch","bush","flower","leaves","wall","window"]:
			if not d.assets.has(k): return false
		F.build(d,int(p.area)-1,p.theme)
	var j=0
	for k in p.items:
		if not d.assets.has(k): return false
		var x=roundf((j+1)*a.width/(p.items.size()+1.0))
		var y=a.height-112-d.assets[k].h*.5
		if k=="boss":
			x=a.width-260
			a.objects=a.objects.filter(func(o):return o.role!="salida")
		elif k in ["moving","bat"]: y-=120
		elif posmod(int(x),1728)<160: x+=200
		F.add(d,int(p.area)-1,k,minf(a.width-110,x),y)
		j+=1
	return true

func place(d,_a,p,_o):
	var a=get_area(d,p)
	if not a or not d.assets.has(p.asset): return false
	F.add(d,int(p.area)-1,p.asset,p.x,p.y)
	return true

func tiles(d,_a,p,_o):
	if not get_area(d,p) or not d.assets.has(p.asset) or p.count<1 or p.count>128: return false
	F.paint(d,int(p.area)-1,p.asset,p.x,p.y,int(p.count))
	return true

func layer(d,_a,p,_o):
	var a=get_area(d,p)
	if not a: return false
	a.layers.append(F.layer(p.name,p.parallax))
	return true

func configure_layer(d,_a,p,_o):
	var a=get_area(d,p)
	if not a: return false
	for l in a.layers:
		if l.name==p.name and not l.locked:
			l[p.key]=p.value
			return true
	return false

func translate(_d,_a,p,o):
	o.x=p.x
	o.y=p.y
	return true

func behavior(_d,_a,p,o):
	o.role=p.role
	o.components=F.preset(o.role)
	return true

func lives(d,_a,p,_o):
	if p.value<1 or p.value>999: return false
	for diff in d.difficulties: diff["health" if p.tool=="game.health" else "lives"]=int(p.value)
	return true

func growth(d,_a,p,_o):
	d.progression.growth=p.value
	return true

func track(d,_a,p,_o):
	var a=get_area(d,p)
	if not a: return false
	a.music=p.track
	return true
