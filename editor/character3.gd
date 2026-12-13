extends RefCounted
## Character preparation from real skeleton and skin data. Static meshes never acquire a fake rig.
const M=preload("res://runtime/model.gd")
const Library=preload("res://runtime/library.gd")
const PROFILES={"Protagonista":"jugador","Perseguidor":"enemigo","Guardián":"enemigo"}
const HINTS={"idle":["idle","rest"],"walk":["walking","walk"],"run":["running","run"],"jump":["jump"],"attack":["attack","punch"],"death":["death","die"],"hit":["hit","damage"],"cast":["spell","cast"]}

static func scan(node):
	var skeletons=node.find_children("*","Skeleton3D",true,false)
	if skeletons.size()!=1: return {"error":"Se necesita exactamente un esqueleto. Importa un GLB con rig."}
	var sk=skeletons[0]
	var count=sk.get_bone_count()
	if count<2 or count>512: return {"error":"Número de huesos incompatible"}
	var topology={}
	var transforms={}
	for i in count:
		var bone_name=sk.get_bone_name(i)
		var parent=sk.get_bone_parent(i)
		if parent>=count or parent==i or topology.has(bone_name): return {"error":"Jerarquía ambigua"}
		topology[bone_name]="" if parent<0 else sk.get_bone_name(parent)
		transforms[bone_name]=sk.get_bone_rest(i).basis
	var valid=0
	var bbox=AABB()
	for piece in node.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh or not piece.skin: continue
		for n in piece.mesh.get_surface_count():
			var data=piece.mesh.surface_get_arrays(n)
			var weights=data[Mesh.ARRAY_WEIGHTS]
			var bones=data[Mesh.ARRAY_BONES]
			if weights==null or bones==null: continue
			var points=data[Mesh.ARRAY_VERTEX]
			if points.size()==0: continue
			var stride=weights.size()/points.size()
			if stride not in [4,8] or bones.size()!=weights.size() or weights.size()!=points.size()*stride: return {"error":"Canales de piel incompletos"}
			for index in points.size():
				var sum=0.0
				for j in stride:
					var at=index*stride+j
					if not is_finite(weights[at]) or weights[at]<0 or (weights[at]>0 and (bones[at]<0 or bones[at]>=piece.skin.get_bind_count())): return {"error":"Referencia de peso fuera de rango"}
					sum+=weights[at]
				if abs(sum-1)>.03: return {"error":"Pesos sin normalizar"}
			valid+=points.size()
		var b=piece.mesh.get_aabb()
		bbox=bbox.merge(b) if bbox.has_volume() else b
	if not valid: return {"error":"La malla no incluye pesos utilizables"}
	var anim=Library.animator(node)
	var clips=Array(anim.get_animation_list()) if anim else []
	var mapping={}
	for k in HINTS:
		var match_name=""
		for clip in clips:
			if clip==M.ANIMS[k]:
				match_name=clip
				break
			for hint in HINTS[k]:
				if not match_name and clip.to_lower().contains(hint): match_name=clip
		mapping[k]=match_name
	return {"error":"","topology":topology,"rest":transforms,"count":count,"weighted":valid,"height":bbox.size.y,"clips":clips,"mapping":mapping,"skeleton":sk,"player":anim}

static func compatible(left,right):
	if left.error or right.error or left.topology!=right.topology: return false
	for bone in left.rest:
		if not left.rest[bone].is_equal_approx(right.rest[bone]): return false
	return true

static func apply(obj,profile,info,height):
	if info.error: return info.error
	if not PROFILES.has(profile): return "Perfil desconocido"
	for key in ["idle","walk","run"] if profile=="Protagonista" else ["idle","walk","attack"]:
		if not info.mapping.get(key): return "Falta el clip "+key+". Revisa Animaciones."
	M.set_role(obj,PROFILES[profile])
	obj.animations=info.mapping.duplicate()
	obj.components.height=height
	if profile=="Guardián":
		obj.components.merge({"range":9,"hp":140,"patrol":1,"speed":1.65,"damage":25},true)
	return ""

static func panel(p):
	var o=p.o
	var studio=p.app
	p.section("Noel Character Studio 3D")
	if not o:
		p.text("Selecciona un personaje existente o crea una instancia desde un modelo.")
		var options=p.d.assets.keys().filter(func(key):return p.d.assets[key].role in ["jugador","enemigo"] or p.d.assets[key].get("bones",false))
		for key in options:
			p.button("+ "+p.d.assets[key].label,func():
				studio.place(key,studio.stage.focus)
				studio.navigate("Personajes"))
		p.button("Reconstruir fotografía",studio.navigate.bind("Laboratorio 3D"))
		return
	var node=studio.stage.world.nodes.get(o.id)
	if not node:
		p.text("Activa la visibilidad de la instancia")
		return
	var info=scan(node)
	if info.error:
		p.text(info.error)
		return
	p.text("%d huesos · %d vértices ponderados · %d animaciones"%[info.count,info.weighted,info.clips.size()])
	var options=PROFILES.keys()
	var menu=p.UI.choice(p.body,options,"Protagonista" if o.role=="jugador" else "Perseguidor",func(_v):pass)
	var height=p.UI.number(p.body,"Altura (m)",o.components.get("height",1.75),.65,3.5,.05,func(_n):pass)
	p.button("Preparar personaje",func():
		if o.locked: return studio.message("Objeto bloqueado")
		var d=studio.db.data.duplicate(true)
		var obj=M.locate(d.levels[studio.idx],o.id)
		var problem=apply(obj,options[menu.selected],info,height.value)
		if problem: studio.message(problem)
		else: studio.commit(d,"Esqueleto, clips, colisión y perfil validados"),true)
	p.button("Asignar y probar movimientos",studio.navigate.bind("Animaciones"))
	p.text("Reutilizar el perfil de una instancia con la misma jerarquía y orientación de reposo.")
	for origin in p.a.objects:
		if origin.id==o.id or not origin.has("animations") or not studio.stage.world.nodes.has(origin.id): continue
		p.button("Usar perfil · "+origin.label,func():
			if o.locked: return studio.message("Objeto bloqueado")
			var source=scan(studio.stage.world.nodes[origin.id])
			if not compatible(info,source): return studio.message("Esqueletos incompatibles")
			for alias in origin.animations.values():
				if alias and not alias in info.clips: return studio.message("No existe el clip "+alias+" en el destino")
			var d=studio.db.data.duplicate(true)
			M.locate(d.levels[studio.idx],o.id).animations=origin.animations.duplicate()
			studio.commit(d,"Perfil de animaciones reutilizado"))
