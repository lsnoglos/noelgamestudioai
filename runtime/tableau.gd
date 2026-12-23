extends RefCounted
## Shared, data-only contract for side-scrolling dioramas. No external paths.
const V=preload("res://runtime/validate.gd")
const ART=["retablod1","retabloed","retablo6e","retablo00"]
const NAMES=["Soldado","Errante","Corredora","Escupidor","Coloso","Casa","Iglesia","Farol","Automóvil","Veranera","Botiquín","Batería","Destino"]
const SCENES=["Calle colonial","Catedral","Hospital","Supermercado","Recolección","San Juan"]
const W=2800
const FLOOR_Y=525
const COLOURS=["#ffffff","#edb46b","#79ebdf","#ee7784","#bbb1ff"]
const PARTS=["Cabeza","Torso","Brazos","Piernas"]
const LOOKS=["Centinela","Errante","Sombra","Basalto"]

static func integer(x,lo,hi):
	return V.finite(x,lo,hi) and floor(x)==x

static func validate(d):
	if d.has("closing") and not V.string_keys(d,["closing"],180): return "Créditos incorrectos"
	if not integer(d.tableau,1,1) or d.has("chess") or d.has("racing"): return "Formato de escena incompatible"
	for a in d.levels:
		if not a is Dictionary or not a.get("set") is Dictionary: return "Falta la escena"
		var s=a.set
		if not V.string_keys(s,["intro","goal"],180) or not integer(s.get("sky"),0,5) or not s.get("cast") is Array or s.cast.size()>90 or not s.get("cure") is bool: return "Escena inválida"
		var hero=0
		var gate=0
		for p in s.cast:
			if not p is Dictionary or not integer(p.get("type"),0,12) or not V.finite(p.get("x"),45,W-45) or not V.finite(p.get("y"),410,600) or not V.finite(p.get("scale"),.6,1.7) or not integer(p.get("color"),0,4) or not integer(p.get("modules"),1,4) or not V.finite(p.get("speed"),25,240) or not integer(p.get("hp"),1,80): return "Ficha de escena inválida"
			if not p.get("parts") is Array or p.parts.size()!=4: return "Faltan piezas"
			for part in p.parts:
				if part is String:
					if not d.assets.has(part) or not d.assets[part] is Dictionary or d.assets[part].get("local")!=true: return "Dibujo ausente"
				elif not integer(part,0,3): return "Pieza inválida"
			if p.type==0: hero+=1
			if p.type==12: gate+=1
		if hero!=1 or gate!=1: return "Se necesita un protagonista y un destino"
	return ""

static func actor(k,x,y=FLOOR_Y):
	var skin=[0,1,2,1,3][k] if k<=4 else 0
	return {"type":k,"x":clampf(x,45,W-45),"y":y,"parts":[skin,skin,skin,skin],"scale":1.0,"color":2 if k==3 else 0,"modules":2,"speed":[180,52,151,42,71][k] if k<=4 else 80,"hp":[10,3,2,4,24][k] if k<=4 else 1}

static func dimensions(o):
	return [Vector2(78,144),Vector2(80,140),Vector2(88,131),Vector2(88,151),Vector2(172,228),Vector2(161*o.modules,161),Vector2(286,238),Vector2(62,232),Vector2(240,108),Vector2(175,113),Vector2(46,41),Vector2(36,53),Vector2(83,126)][o.type]*o.scale
