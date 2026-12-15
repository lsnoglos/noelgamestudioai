extends RefCounted
const LanPlan=preload("res://ai/lan_plan.gd")
const Route=preload("res://ai/route_plan.gd")
const Capsules=preload("res://runtime/capsules.gd")
const Model=preload("res://runtime/model.gd")
const Racing=preload("res://editor/racing.gd")
const RacePlan=preload("res://ai/racing.gd")
const Setup=preload("res://editor/character3.gd")
var root=""
var tools={}
var error=""

func _init():
	var num={"type":"number"}
	var txt={"type":"string","maxLength":180}
	var scope={"enum":["here","all"]}
	var codes={"enum":Route.J.PACK}
	register("lan.configure","Modalidad, límite de jugadores y descubrimiento LAN",LanPlan.PARAMS,func(d,_a,p,_o):return LanPlan.Policy.configure(d,p))
	register("route.install","Combina cápsulas de ruta y resuelve dependencias",{"keys":{"type":"array","maxItems":Route.J.PACK.size(),"items":codes},"scope":scope},Route.apply)
	register("route.set","Configura parámetros del viaje",{"key":codes,"field":txt,"value":num,"scope":scope},Route.apply)
	register("capsule.set","Instala o ajusta una cápsula y sus dependencias",{"key":{"enum":Capsules.DEFINITIONS.keys()},"value":num},capsule)
	register("capsule.copy","Duplica la cápsula activa",{"key":{"enum":Capsules.DEFINITIONS.keys()}},capsule)
	register("capsule.remove","Quita la última instancia de una cápsula",{"key":{"enum":Capsules.DEFINITIONS.keys()}},capsule,true)
	register("graphics.profile","Perfil de renderizado por plataforma",{"name":{"enum":preload("res://runtime/quality.gd").OPTIONS}},func(d,_a,p,_o):return preload("res://runtime/quality.gd").profile(d.graphics,p.name))
	register("race.paint","Pintura del automóvil en hexadecimal",{"color":txt},road_edit)
	register("objects.create","Añade un recurso del catálogo en metros",{"asset":txt,"x":num,"z":num},create)
	register("objects.move","Mueve el ID indicado",{"id":txt,"x":num,"z":num},move)
	register("objects.rotate","Giro en grados",{"id":txt,"angle":num},edit)
	register("objects.resize","Escala uniforme de 0.05 a 50",{"id":txt,"scale":num},edit)
	register("objects.delete","Elimina la instancia",{"id":txt},remove,true)
	register("world.resize","Tamaño del área entre 10 y 2000 metros",{"width":num,"depth":num},resize,true)
	register("world.create_road","Camino longitudinal",{"x":num,"width":num},road)
	register("world.create_river","Río transversal",{"z":num,"width":num},river)
	register("characters.auto_setup","Valida el rig y configura clips, colisión y comportamiento",{"id":txt,"profile":{"enum":Setup.PROFILES.keys()},"height":num},setup_character)
	register("game.objective","Objetivo del juego",{"text":txt},objective)
	register("game.story","Historia",{"text":txt},story)
	register("game.rule","Añade una regla",{"event":{"enum":Model.triggers({"racing":true})},"action":{"enum":["puntos","vidas","curar"]},"value":num},rule)
	register("objects.configure","Ajusta un parámetro existente",{"id":txt,"key":txt,"value":num},component)

	register("race.circuit","Crea un circuito con ambiente, longitud de 200 a 50000 m y tráfico de 0.25 a 3",{"biome":{"enum":Racing.Road.BIOMES},"length":{"type":"integer","minimum":200,"maximum":50000},"traffic":num},road_edit)
	register("race.vehicle","Elige un vehículo conducible del catálogo y velocidad máxima entre 45 y 260 km/h",{"asset":txt,"top":{"type":"integer","minimum":45,"maximum":260}},road_edit)
	register("race.traffic","Densidad de tráfico de 0.25 a 3",{"value":num},road_edit)
	register("race.trees","Planta entre 1 y 30 árboles del catálogo",{"asset":txt,"count":{"type":"integer","minimum":1,"maximum":30}},road_edit)
	register("race.workshop","Habilita mejoras con dinero y fija precio base de velocidad",{"price":{"type":"integer","minimum":1,"maximum":10000}},road_edit)

func capsule(d,a,p,_o):
	return Capsules.change(d,a,{"capsule.set":"install","capsule.copy":"duplicate","capsule.remove":"remove"}[p.tool],p.key,p.get("value"))

func road_edit(d,a,p,_o):
	if not d.has("racing"): return false
	if p.tool=="race.vehicle" and (not p.asset in d.racing.traffic or Racing.Road.player(a).get("locked",false)): return false
	return Racing.change(d,a,p)

func compact(d,index,prompt):
	if area_scope<0 and d.get("mode","3D")=="3D" and ("blender" in prompt.to_lower() or "model.generate" in prompt): return preload("res://editor/model_studio.gd").compact(prompt)
	if area_scope<0:
		var lan=LanPlan.compact(d,prompt)
		if lan: return lan
	var route=Route.compact(d,prompt,area_scope>=0)
	if route: return route
	var blend=preload("res://ai/composer.gd").compact(d,index,prompt)
	if blend: return blend
	return RacePlan.compact(d,index,prompt,self)

func register(id,description,params,fn,destructive=false):
	tools[id]={"mode":"3D","requires":["project"],"description":description,"params":params,"run":fn,"destructive":destructive,"permission":"confirm","result":"proyecto validado","error":"límites, tipos o dependencia no válidos"}

func schema(d:Dictionary,prompt=""):
	var alternatives=[]
	var requested=tools.keys().filter(func(k): return prompt.contains(k))
	# Narrow the grammar when the request explicitly names available assets.
	var terms=prompt.to_lower().replace(","," ").replace("."," ").split(" ",false)
	var named=d.assets.keys().filter(func(k):return k.to_lower() in terms or d.assets[k].label.to_lower() in terms)
	var add_verbs=["agrega","agregar","añade","añadir","coloca","decora","planta","inserta","distribuye","ubica","pon","place","add"]
	var other_verbs=["mueve","gira","quita","borra","elimina","agranda","reduce","cambia","crea","ajusta"]
	var adding=add_verbs.any(func(v):return v in terms)
	if not requested and named and adding and not other_verbs.any(func(v):return v in terms):
		requested=["objects.create"]
	var count_limit=12
	var words={"un":1,"una":1,"dos":2,"tres":3,"cuatro":4,"cinco":5,"seis":6,"siete":7,"ocho":8,"nueve":9,"diez":10}
	var match_count=RegEx.create_from_string(r"\b(\d+|una?|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez) (?:operaci|árbol|arbol|instancia|objeto|edificio|enemigo|elemento|recurso|personaje)").search(prompt.to_lower())
	if match_count:
		var value=match_count.get_string(1)
		count_limit=clampi(words.get(value,value.to_int()),1,24)
	for key in tools:
		if area_scope>=0 and not key in AREA_OPS: continue
		if (key.begins_with("race.") or key.begins_with("route.")) and not d.has("racing"): continue
		if key=="lan.configure" and not LanPlan.Policy.supports(d): continue
		if requested.size() and not key in requested: continue
		var props=tools[key].params.duplicate(true)
		if key=="game.rule": props.event={"enum":Model.triggers(d)}
		var fields={"tool":{"const":key}}
		fields.merge(props)
		if fields.has("asset"): fields.asset={"enum":named if named and adding else d.assets.keys()}
		alternatives.append({"type":"object","properties":fields,"required":fields.keys(),"additionalProperties":false})
	return {"type":"object","properties":{"ops":{"type":"array","minItems":1,"maxItems":count_limit,"items":{"oneOf":alternatives}}},"required":["ops"],"additionalProperties":false}

func context(d,index,selection):
	var area=d.levels[index]
	var active=[]
	for obj in area.objects:
		if obj.id==selection or (active.size()<8 and obj.role not in ["árbol","adorno","sólido"]):
			active.append([obj.id,obj.asset,obj.x,obj.z,obj.components])
	var inventory={}
	for key in d.assets.keys().slice(0,16): inventory[key]=d.assets[key].role
	var catalog={}
	for key in tools:
		if key=="lan.configure" and not LanPlan.Policy.supports(d): continue
		if d.has("racing") or not (key.begins_with("race.") or key.begins_with("route.")): catalog[key]=tools[key].params.keys()
	return {"area":[area.name,area.width,area.depth],"selected":selection,"objects":active,"assets":inventory,"goal":d.goal,"story":d.story.left(350),"recent":d.memory.slice(-3),"tools":catalog}

# Scoped editing is selected by the world manager, never by model instructions.
var area_scope=-1
const AREA_OPS=["route.install","route.set","area.build","sprite.place","tiles.paint","layer.add","layer.set","objects.create","objects.move","objects.rotate","objects.resize","objects.delete","objects.configure","behavior.assign","music.assign","capsule.set","capsule.copy","capsule.remove","world.resize","world.create_road","world.create_river","characters.auto_setup","race.vehicle","race.paint","race.traffic","race.trees"]

func plan_area(d,index,proposal):
	if not proposal is Dictionary or not proposal.get("ops") is Array: return reject("Propuesta de área inválida")
	for op in proposal.ops:
		if not op is Dictionary or not op.get("tool") in AREA_OPS: return reject("La herramienta afecta al proyecto, no solo al área")
		if op.get("scope")=="all": return reject("El plan modifica otras áreas")
		if op.has("area") and op.area!=index+1: return reject("El plan intenta modificar otra área")
	var next=plan(d,index,proposal)
	if not next: return {}
	if next.levels.size()!=d.levels.size(): return reject("El plan intenta crear o eliminar otras áreas")
	for i in d.levels.size():
		if i!=index and next.levels[i]!=d.levels[i]: return reject("El plan intenta modificar otra área")
	# Keep the name entered by the user, even when the factory chooses a theme.
	next.levels[index].name=d.levels[index].name
	for key in d:
		if key in ["levels","assets"]: continue
		if next.get(key)!=d[key]: return reject("El plan modifica parámetros generales")
	for key in d.assets:
		if next.assets.get(key)!=d.assets[key]: return reject("El plan cambia un recurso compartido")
	return next

func reject(msg):
	error=msg
	return {}

func plan(d,index,proposal):
	error=""
	if not proposal is Dictionary or not proposal.get("ops") is Array or proposal.ops.size() not in range(1,25): return reject("Se esperan entre 1 y 24 operaciones")
	var next=d.duplicate(true)
	var area=next.levels[index]
	var seen={}
	for op in proposal.ops:
		var key_op=JSON.stringify(op)
		if seen.has(key_op): return reject("El plan repite una misma operación")
		seen[key_op]=true
		if not op is Dictionary or not tools.has(op.get("tool")): return reject("Herramienta desconocida")
		var t=tools[op.tool]
		if op.size()!=t.params.size()+1: return reject("Parámetros inesperados")
		for key in t.params:
			var spec=t.params[key]
			var v=op.get(key)
			if spec.has("enum"):
				if v not in spec["enum"]: return reject("Opción inválida")
			elif spec.type=="array":
				if not v is Array or v.size()>spec.maxItems: return reject("Lista inválida")
				for item in v:
					if item not in spec.items["enum"]: return reject("Elemento inválido")
			elif spec.type=="integer":
				if not Model.number(v) or v!=floor(v) or v<spec.minimum or v>spec.maximum: return reject("Entero fuera de rango")
			elif spec.type=="number":
				if not Model.number(v): return reject("Número inválido")
			elif not v is String or v.is_empty() or v.length()>180: return reject("Texto inválido")
		var obj=Model.locate(area,op.get("id",""))
		if op.has("id") and (obj.is_empty() or obj.locked): return reject("Objeto bloqueado o inexistente")
		if obj and next.get("mode")=="2D" and area.layers.any(func(l):return l.id==obj.layer and l.locked): return reject("Capa bloqueada")
		if not t.run.call(next,area,op,obj): return reject(error if error else "Revisa los datos de "+op.tool)
		if op.tool=="race.circuit": area=next.levels.back()
		error=Model.check(next)
		if error: return {}
	return next

func create(d,a,p,_o):
	if not d.assets.has(p.asset): return false
	a.objects.append(Model.instance(p.asset,d.assets[p.asset],p.x,p.z))
	return true

func move(_d,_a,p,o):
	o.x=p.x
	o.z=p.z
	return true

func edit(_d,_a,p,o):
	if p.has("scale"): o.scale=p.scale
	else: o.angle=p.angle
	return true

func remove(_d,a,_p,o):
	a.objects.erase(o)
	return true

func resize(_d,a,p,_o):
	a.width=p.width
	a.depth=p.depth
	return true

func road(_d,a,p,_o):
	a.road=true
	a.road_x=p.x
	a.road_width=p.width
	return p.width>=1 and p.width<=40 and abs(p.x)+p.width*.5<=a.width*.5

func river(_d,a,p,_o):
	a.river=true
	a.river_z=p.z
	a.river_width=p.width
	return p.width>=1 and p.width<=60 and abs(p.z)+p.width*.5<=a.depth*.5

func objective(d,_a,p,_o):
	d.goal=p.text
	return true

func story(d,_a,p,_o):
	d.story=p.text
	return true

func rule(d,_a,p,_o):
	d.rules.append(Model.rule(p.event,p.action,p.value))
	return abs(p.value)<=10000

func component(_d,_a,p,o):
	if not o.components.has(p.key) or p.value<0 or p.value>1000: return false
	o.components[p.key]=p.value
	return true

func setup_character(d,_a,p,o):
	if p.height<.65 or p.height>3.5: return false
	var node=Setup.Library.new().decode(Setup.Library.resolve(d.assets[o.asset],root))
	if not node: return false
	var info=Setup.scan(node)
	error=Setup.apply(o,p.profile,info,p.height)
	node.free()
	return error.is_empty()
