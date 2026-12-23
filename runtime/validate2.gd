extends RefCounted
const V=preload("res://runtime/validate.gd")
const ENEMIES=["patrulla","saltador","volador","perseguidor","tirador","jefe"]
const SOLID=["suelo","móvil","bloque","rebote","puerta"]
const ROLES=["jugador","adorno","salud","moneda","vida","escudo","velocidad","vuelo","doble","pulso","llave","trampa","bandera","salida","patrulla","saltador","volador","perseguidor","tirador","jefe","suelo","móvil","bloque","rebote","puerta"]
static func check(d,playable):
	if d.has("tableau"):
		var error=preload("res://runtime/tableau.gd").validate(d)
		if error: return error
		playable=false
	if d.has("chess"):
		var c=d.chess
		if not c is Dictionary or c.size()!=3 or not c.get("cpu") is bool: return "Ajedrez inválido"
		for k in ["palette","level"]:
			if not V.finite(c.get(k),0,2 if k=="palette" else 10) or int(c[k])!=c[k]: return "Opción de ajedrez inválida"
	if not d.get("progression") is Dictionary or not V.finite(d.progression.get("growth"),0,1) or not V.finite(d.progression.get("cap"),1,100): return "Progresión inválida"
	if not d.get("sounds") is Dictionary: return "Falta el mapa de sonidos"
	for key in d.sounds:
		if key not in ["salto","premio","pulso","impacto","daño","paso","cura"] or not d.sounds[key] in ["salto","premio","pulso","impacto","daño","paso","cura","victoria","derrota"]: return "Sonido no válido"
	for entry in d.assets.values():
		if not entry.get("defaults",{}) is Dictionary or not entry.get("loop",true) is bool: return "Plantilla no válida"
		if not entry.file.ends_with(".png") or not entry.role in ROLES or not entry.get("frames") is Array or entry.frames.size() not in range(1,257): return "Sprite inválido"
		if not V.finite(entry.get("fps"),.1,60) or not V.finite(entry.get("layer"),0,255) or not entry.get("clips",{}) is Dictionary: return "Animación inválida"
		for key in ["w","h"]:
			if not V.finite(entry.get(key),1,8192): return "Dimensiones del sprite"
		for frame in entry.frames:
			if not frame is Array or frame.size()!=4: return "Fotograma inválido"
			for i in 4:
				if not V.finite(frame[i],0 if i<2 else 1,8192): return "Recorte inválido"
		for indices in entry.get("clips",{}).values():
			if not indices is Array or not indices or indices.size()>256: return "Secuencia inválida"
			for frame in indices:
				if not V.finite(frame,0,entry.frames.size()-1): return "Índice de fotograma"
	var ids={}
	for a in d.levels:
		if not a is Dictionary or not V.string_keys(a,["name","ground","music","camera"]) or not a.ground.is_valid_html_color() or not a.music in ["ambiente","fortaleza","jefe"] or not a.camera in ["Seguimiento","Fija"]: return "Área 2D inválida"
		if not V.finite(a.get("width"),256,100000) or not V.finite(a.get("height"),256,50000) or not V.finite(a.get("grid"),1,512): return "Dimensiones 2D incorrectas"
		if not a.get("layers") is Array or a.layers.is_empty() or a.layers.size()>256 or not a.get("objects") is Array or a.objects.size()>10000: return "Límites del área"
		var layers={}
		for l in a.layers:
			if not l is Dictionary or not V.string_keys(l,["name","id"]) or layers.has(l.id) or not l.get("visible") is bool or not l.get("locked") is bool or not V.finite(l.get("opacity"),0,1) or not V.finite(l.get("parallax"),0,2) or not V.finite(l.get("speed"),-500,500) or not V.finite(l.get("repeat"),0,100000): return "Capa incorrecta"
			if not l.get("group","") is String: return "Grupo de capas inválido"
			layers[l.id]=l
		var players=0
		for o in a.objects:
			if not o is Dictionary or not V.string_keys(o,["id","asset","role","label","layer","tint"]) or not o.role in ROLES or not d.assets.has(o.asset) or not layers.has(o.layer) or ids.has(o.id): return "Objeto o referencia 2D incorrecta"
			ids[o.id]=true
			if not o.get("hidden") is bool or not o.get("locked") is bool or not o.get("components") is Dictionary or not o.tint.is_valid_html_color(): return "Propiedades incorrectas"
			if not V.finite(o.get("x"),0,a.width) or not V.finite(o.get("y"),0,a.height) or not V.finite(o.get("angle"),-360,360): return "Posición fuera del área"
			for key in ["w","h"]:
				if not V.finite(o.get(key),1,100000 if o.role=="adorno" else 8192): return "Dimensiones fuera de límites"
			if o.role!="adorno" and (layers[o.layer].parallax!=1 or layers[o.layer].speed!=0 or layers[o.layer].repeat!=0): return "El parallax y el desplazamiento requieren una capa decorativa"
			for value in o.components.values():
				if not V.finite(value,0,100000): return "Componente inválido"
			if not o.get("kind","") in ["","Jugador","Enemigo","Jefe","Aliado","NPC","Animal"]: return "Clase de personaje incorrecta"
			if o.role=="jugador" and not o.hidden and layers[o.layer].visible: players+=1
		if playable and not d.has("chess") and players!=1: return "Área «%s» · %d jugadores, %d visibles. Deja uno visible. Revisa Personajes y la visibilidad."%[a.name,a.objects.filter(func(it):return it.role=="jugador").size(),players]
	return ""
