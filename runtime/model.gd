extends RefCounted
## Only data. No paths to executables or scripts are part of this format.
const Quality=preload("res://runtime/quality.gd")
const Validate=preload("res://runtime/validate.gd")
const VERSION = 1
const ROLES = ["jugador","enemigo","árbol","adorno","sólido","edificio","puente","colección","salud","salida"]
const TRIGGERS = ["temporizador","colisión","misión","poder","adelantar","recoger","eliminar","daño","inicio","entrada","salud","salida"]
const ACTIONS = ["variable","sumar","dinero","inventario","poder","misión","transición","puntos","curar","vidas","mensaje","sonido"]
const SOUNDS = ["ruta","motor","freno","perro","turbo","acelerar","ambiente","salto","paso","pulso","impacto","premio","daño","victoria","derrota","fortaleza","jefe","cura","energy_pulse","energy_plasma","energy_nova","shield_hit","energy_reload"]
const ANIMS = {"idle":"Idle","walk":"Walking_A","run":"Running_A","jump":"Jump_Idle","cast":"Spellcast_Shoot","attack":"Unarmed_Melee_Attack_Punch_A","death":"Death_A","hit":"Hit_A"}
const DIFFICULTIES = [
	{"name":"Fácil","health":125,"lives":4,"speed":0.7,"damage":0.55,"hp":0.75,"cooldown":1.4,"points":0.8},
	{"name":"Normal","health":100,"lives":3,"speed":1.0,"damage":1.0,"hp":1.0,"cooldown":1.0,"points":1.0},
	{"name":"Difícil","health":85,"lives":2,"speed":1.2,"damage":1.4,"hp":1.35,"cooldown":0.8,"points":1.5}]
const KEYS = {"forward":"W","back":"S","left":"A","right":"D","jump":"Space","sprint":"Shift","fire":"F","inventory":"I","pause":"Escape"}

static func triggers(d):
	if not d.has("racing"): return TRIGGERS
	var result=TRIGGERS.duplicate()
	var journey=preload("res://runtime/journey.gd")
	for key in journey.PACK:
		for event in journey.C.DEFINITIONS[key][9]:
			if not event in result: result.append(event)
	return result

static func read(path:String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var json=JSON.new()
	if json.parse(FileAccess.get_file_as_string(path))!=OK: return {}
	var data=json.data
	return data if data is Dictionary else {}

static func uid() -> String:
	return Crypto.new().generate_random_bytes(8).hex_encode()

static func level(title:String) -> Dictionary:
	return {"name":title,"width":200,"depth":200,"river":false,"river_z":0,"river_width":8,"road":false,"road_x":0,"road_width":5,"ground":"#719a59","sun":1.15,"objects":[]}

static func create(title:String) -> Dictionary:
	return {"mode":"3D","author":"","created":Time.get_datetime_string_from_system(true),"format":VERSION,"id":uid(),"name":title,"description":"","genre":"Aventura","story":"","style":"Bosque estilizado","goal":"Alcanza el portal","platforms":["Windows","Android"],
		"levels":[level("Área 1")],"assets":read("res://assets/kit.json"),"audio":{},"volume":0.6,"tempo":86,
		"difficulties":DIFFICULTIES.duplicate(true),"keys":KEYS.duplicate(),"touch":{"sensitivity":0.004,"deadzone":0.12,"size":1.0,"opacity":0.78,"left":false},
		"menu":{"play":"Nueva partida","win":"¡Victoria!","lose":"Fin de la partida","accent":"#65e7bd","x":0.5,"y":0.5},
		"graphics":{"fps":60,"shadows":true,"distance":95,"width":1280,"height":720},
		"rules":[rule("recoger","puntos",50),rule("eliminar","puntos",100),rule("salud","curar",35)],
		"history":[],"memory":[]}

static func rule(event,action,value) -> Dictionary:
	return {"event":event,"action":action,"value":value,"min_items":0,"message":"","sound":"premio"}

static func instance(key:String,entry:Dictionary,x:float,z:float) -> Dictionary:
	var obj = {"id":uid(),"asset":key,"label":entry.label,"role":entry.role,"x":x,"y":0.0,"z":z,"angle":0.0,"scale":1.0,"locked":false,"hidden":false,"tint":"","components":{}}
	set_role(obj,entry.role)
	return obj

static func set_role(obj:Dictionary,role:String):
	obj.role=role
	var params={}
	match role:
		"enemigo": params={"hp":60,"speed":2.6,"damage":16,"range":15,"interval":1.25,"patrol":2.4,"reach":1.8}
		"jugador": params={"speed":5,"run":8,"jump":7,"power":32,"interval":0.4}
		"salida": params={"required":0}
	if role in ["enemigo","jugador"]: obj.animations=ANIMS.duplicate()
	obj.components=params

static func locate(area:Dictionary,id:String) -> Dictionary:
	for o in area.objects:
		if o.id==id: return o
	return {}

static func safe_file(name) -> bool:
	return name is String and name==name.get_file() and name.is_valid_filename() and name.get_extension().to_lower() in ["glb","png","wav","ogg","mp3"]

static func check(d:Dictionary, playable=false) -> String:
	if d.get("format")!=VERSION or not d.get("name") is String or d.name.strip_edges().is_empty(): return "Nombre o formato inválido"
	if not d.get("levels") is Array or d.levels.is_empty() or d.levels.size()>100: return "Áreas inválidas"
	for field in ["assets","keys","touch","menu","graphics","audio"]:
		if not d.get(field) is Dictionary: return "Falta "+field
	for field in ["difficulties","history","memory","rules"]:
		if not d.get(field) is Array: return "Falta "+field
	if d.has("lan") and (not preload("res://runtime/lan_config.gd").supports(d) or not preload("res://runtime/lan_config.gd").valid(d.lan)): return "Configuración LAN incompatible"
	var check_graphics=Quality.check(d.graphics)
	if check_graphics: return check_graphics
	if d.difficulties.is_empty(): return "Falta dificultad"
	var invalid=Validate.check_project(d)
	if invalid: return invalid
	if not Validate.string_keys(d.keys,KEYS.keys(),64) or d.keys.size()!=KEYS.size(): return "Acciones de entrada inválidas"
	for k in d.assets:
		var a=d.assets[k]
		if not a is Dictionary or not safe_file(a.get("file")) or (d.get("mode","3D")=="3D" and (not a.get("role") in ROLES or a.file.get_extension()!="glb")) or not a.get("label") is String: return "Recurso inválido"
	for k in d.audio:
		if not k in SOUNDS or not d.audio[k] is Dictionary or not safe_file(d.audio[k].get("file")) or d.audio[k].file.get_extension().to_lower() not in ["wav","mp3","ogg"]: return "Audio inválido"
	for r in d.rules:
		if not r is Dictionary or not r.get("event") in triggers(d) or not r.get("action") in ACTIONS or not r.get("sound") in SOUNDS: return "Regla inválida"
	invalid=preload("res://runtime/widgets.gd").validate(d)
	if invalid: return invalid
	invalid=preload("res://runtime/progression.gd").check(d,ACTIONS,SOUNDS)
	if invalid: return invalid
	if d.get("mode","3D")=="2D": return preload("res://runtime/validate2.gd").check(d,playable)
	if d.get("mode","3D")!="3D": return "Modalidad desconocida"
	var ids={}
	for a in d.levels:
		if not a is Dictionary or not a.get("objects") is Array or a.objects.size()>10000: return "Instancias inválidas"
		for k in ["width","depth","river_z","river_width","road_x","road_width","sun"]:
			if not number(a.get(k)): return "Dimensión inválida"
		if min(a.width,a.depth)<10 or max(a.width,a.depth)>2000: return "Mapa de 10 a 2000 metros"
		invalid=preload("res://runtime/capsules.gd").check(d,a)
		if invalid: return invalid
		invalid=Validate.check_area(a)
		if invalid: return invalid
		var players=0
		for o in a.objects:
			if not o is Dictionary or not o.get("id") is String or ids.has(o.id) or not d.assets.has(o.get("asset")) or not o.get("role") in ROLES: return "Referencia inválida o ID repetido"
			if not o.get("label") is String or not o.get("components") is Dictionary: return "Objeto incompleto"
			if not Quality.material_ok(o,d.graphics): return "Parámetros PBR inválidos"
			if not Validate.check_object(o): return "Componente incompleto"
			ids[o.id]=true
			for key in ["x","y","z","angle","scale"]:
				if not number(o.get(key)): return "Coordenada inválida"
			if abs(o.x)>a.width/2.0 or abs(o.z)>a.depth/2.0 or o.scale<0.05 or o.scale>50 or abs(o.y)>500: return o.label+" fuera de límites"
			for v in o.components.values():
				if not number(v) or v<0 or v>100000: return "Parámetro inválido"
			if not o.get("kind","") in ["","Jugador","Enemigo","Jefe","Aliado","NPC","Animal"]: return "Clase de personaje incorrecta"
			if o.role=="jugador" and not o.get("hidden",false): players+=1
		if playable and players!=1: return "Área «%s» · %d jugadores, %d visibles. Deja uno visible. Revisa Personajes y la visibilidad."%[a.name,a.objects.filter(func(it):return it.role=="jugador").size(),players]
	if d.has("racing"): return preload("res://runtime/drive.gd").check(d,playable)
	return ""

static func number(n) -> bool:
	return (n is float or n is int) and is_finite(n)
