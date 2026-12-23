extends RefCounted
## Reject malformed documents before creating controls, colliders or native resources.
static func finite(v,lo=-1e5,hi=1e5):
	return (v is float or v is int) and is_finite(v) and v>=lo and v<=hi

static func string_keys(data,keys,max_size=2048):
	for k in keys:
		if not data.get(k) is String or data[k].length()>max_size: return false
	return true

static func check_project(d):
	if not finite(d.get("area_index",0),0,99) or not d.get("author","") is String or not d.get("created","") is String: return "Metadatos del proyecto inválidos"
	if not string_keys(d,["id","genre","story","style","description","goal"],16000) or not d.id.is_valid_hex_number(false) or d.id.length()!=16: return "Identidad o narrativa inválida"
	if not finite(d.get("volume"),0,1) or not finite(d.get("tempo"),30,300): return "Audio fuera de rango"
	if not string_keys(d.menu,["play","win","lose","accent"]) or not d.menu.accent.is_valid_html_color(): return "Estilo de menú inválido"
	if not finite(d.menu.get("x"),0,1) or not finite(d.menu.get("y"),0,1): return "Anclaje de menú inválido"
	if not finite(d.touch.get("size"),.4,2) or not finite(d.touch.get("opacity"),0,1) or not finite(d.touch.get("deadzone"),0,1) or not finite(d.touch.get("sensitivity"),0,.1) or not d.touch.get("left") is bool: return "Controles táctiles inválidos"
	if not d.touch.get("tilt",false) is bool or not finite(d.touch.get("tilt_gain",2),.2,5) or not finite(d.touch.get("tilt_dead",.1),0,.6) or not finite(d.touch.get("tilt_zero",0),-2,2): return "Inclinación inválida"
	if not d.touch.get("positions",{}) is Dictionary: return "Faltan anclajes de controles"
	for pt in d.touch.get("positions",{}).values():
		if not pt is Array or pt.size()!=2 or not finite(pt[0],0,1) or not finite(pt[1],0,1): return "Anclaje táctil inválido"
	for k in ["width","height","fps","distance"]:
		if not finite(d.graphics.get(k),1,8192): return "Perfil gráfico inválido"
	if not d.graphics.get("shadows") is bool: return "Perfil gráfico incompleto"
	for diff in d.difficulties:
		if not diff is Dictionary or not string_keys(diff,["name"]): return "Dificultad inválida"
		for field in ["health","lives","speed","damage","hp","cooldown","points"]:
			if not finite(diff.get(field),.01,10000): return "Parámetros de dificultad inválidos"
	for r in d.rules:
		if not r is Dictionary or not r.get("message") is String or not finite(r.get("value")) or not finite(r.get("min_items"),0,10000): return "Regla incompleta"
	if d.rules.size()>256 or d.memory.size()>100 or d.history.size()>200 or d.assets.size()>5000: return "El proyecto supera los límites de esta versión"
	for h in d.memory:
		if not h is Dictionary or not string_keys(h,["request"]): return "Memoria inválida"
	for h in d.history:
		if not h is Dictionary or not string_keys(h,["change"]): return "Historial inválido"
	for entry in d.assets.values()+d.audio.values():
		if not entry is Dictionary or not entry.get("tags","") is String or not entry.get("author","") is String or not entry.get("local",false) is bool or not string_keys(entry,["label","license","sha256","file"]): return "Ficha de recurso incompleta"
		if entry.sha256.length()!=64 or not entry.sha256.is_valid_hex_number(false): return "Hash de recurso inválido"
		if entry.get("local",false) and entry.file.get_basename()!=entry.sha256: return "Referencia local inválida"
		if not entry.get("ambient_clip","") is String or entry.get("ambient_clip","").length()>128: return "Clip ambiental inválido"
		if not entry.get("boxes",[]) is Array or entry.get("boxes",[]).size()>128: return "Colisiones inválidas"
		for box in entry.get("boxes",[]):
			if not box is Array or box.size()!=6: return "Colisión incompleta"
			for i in 6:
				if not finite(box[i],-1000 if i<3 else .001,1000): return "Medidas de colisión inválidas"
	return ""

static func check_area(a):
	if not string_keys(a,["name","ground"]) or not a.ground.is_valid_html_color(): return "Área incompleta"
	if not a.get("river") is bool or not a.get("road") is bool: return "Superficies incompletas"
	if a.road and (a.road_width<1 or abs(a.road_x)+a.road_width*.5>a.width*.5): return "Camino fuera de los límites"
	if a.river and (a.river_width<1 or abs(a.river_z)+a.river_width*.5>a.depth*.5): return "Río fuera de los límites"
	return ""

static func check_object(o):
	if not o.get("locked") is bool or not o.get("hidden") is bool or not o.get("tint") is String: return false
	if not o.id.is_valid_hex_number(false) or o.id.length()!=16: return false
	if o.tint and not o.tint.is_valid_html_color(): return false
	if o.role in ["enemigo","jugador"]:
		if not o.get("animations") is Dictionary: return false
		for clip in o.animations.values():
			if not clip is String: return false
	if o.role=="enemigo" and not o.components.has_all(["hp","speed","damage","range","interval","patrol","reach"]): return false
	if o.role=="jugador" and not o.components.has_all(["speed","run","jump","power","interval"]): return false
	if o.role=="salida" and not o.components.has("required"): return false
	return true
