extends RefCounted
const V=preload("res://runtime/validate.gd")
const OPTIONS=["Económico","Equilibrado","Avanzado","Cinematográfico","Personalizado"]
const TONES=["Lineal","Filmic","ACES","AgX"]
const SKIES=["Automático","Nubes","Ocaso","Procedural"]
const MAPS=["albedo_map","normal_map","roughness_map","metallic_map","ao_map"]
const FLAGS=["shadows","ssr","ssao","gi","glow","advanced"]
const LIMITS={"exposure":[.25,3],"contrast":[.6,1.6],"saturation":[0,2],"density":[.1,1],"distance":[25,500]}
const CUSTOM={"roughness":[.02,1],"metallic":[0,1],"relief":[0,2],"occlusion":[0,1]}
const PRESETS=[
	[false,false,false,false,false,false,1,1,1,.24,95,"Filmic"],
	[true,false,false,false,false,false,1.1,1.05,1.08,.55,160,"Filmic"],
	[true,true,true,false,true,true,1.12,1.05,1.08,.84,210,"ACES"],
	[true,true,true,true,true,true,1.18,1.08,1.1,1,270,"ACES"]]

static func profile(g,name):
	if not name in OPTIONS: return false
	if name=="Personalizado":
		if not g.has("profile"): profile(g,"Equilibrado")
	else:
		var keys=FLAGS+LIMITS.keys()+["tone"]
		var row=PRESETS[OPTIONS.find(name)]
		for i in keys.size(): g[keys[i]]=row[i]
	g.profile=name
	if not g.has("sky"): g.sky="Automático"
	return true

static func renderer(d,target):
	if d.get("mode")=="2D" or target=="Web" or not d.graphics.get("advanced",false): return "gl_compatibility"
	return "mobile" if target=="Android" else "forward_plus"

static func check(g):
	for key in FLAGS:
		if g.has(key) and not g[key] is bool: return "Opción gráfica incorrecta"
	for key in LIMITS:
		if g.has(key) and (key!="distance" or g.has("profile")) and not V.finite(g[key],LIMITS[key][0],LIMITS[key][1]): return "Valor gráfico fuera de rango · "+key
	if not g.get("profile","Equilibrado") in OPTIONS or not g.get("tone","Filmic") in TONES or not g.get("sky","Automático") in SKIES: return "Perfil, cielo o curva de color incorrectos"
	var maps=g.get("maps",{})
	if not maps is Dictionary or maps.size()>100: return "Máximo 100 mapas PBR"
	for key in maps:
		var e=maps[key]
		if not key is String or key.length()!=64 or not key.is_valid_hex_number(false) or not e is Dictionary or not V.string_keys(e,["file","label","license","sha256"]) or e.sha256!=key or e.file!=key+".png" or e.get("local")!=true: return "Mapa PBR inválido"
	return ""

static func material_ok(o,g):
	var p=o.get("pbr",{})
	if not p is Dictionary: return false
	for key in p:
		if key in CUSTOM:
			if not V.finite(p[key],CUSTOM[key][0],CUSTOM[key][1]): return false
		elif not key in MAPS or not p[key] is String or not p[key] in g.get("maps",{}): return false
	return true

static func prune(d):
	if not d.get("graphics",{}).has("maps"): return
	var used={}
	for a in d.levels:
		for o in a.objects:
			for k in MAPS:
				if o.get("pbr",{}).has(k): used[o.pbr[k]]=true
	for key in d.graphics.maps.keys():
		if not used.has(key): d.graphics.maps.erase(key)
