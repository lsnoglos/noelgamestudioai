extends RefCounted
## Bounded declarative geometry, never executable instructions.
const V=preload("res://runtime/validate.gd")
const KIND="Composición"
const SHAPES=["box","cylinder","cone","sphere","brick_wall","stairs"]
const MATERIALS=["brick","concrete","metal","wood","glass","plastic","energy","stone"]
const ROLES=["sólido","adorno","edificio","puente"]
const FIELDS=["shape","at","size","color","material","copies","step"]

static func vec(v,lo,hi):
	return v is Array and v.size()==3 and v.all(func(x):return V.finite(x,lo,hi))

static func valid(r):
	if not r is Dictionary or r.size()!=4 or not r.has_all(["kind","label","role","parts"]) or r.kind!=KIND: return false
	if not r.label is String or r.label.strip_edges().is_empty() or r.label.length()>80 or not r.role in ROLES: return false
	if not r.parts is Array or r.parts.is_empty() or r.parts.size()>12: return false
	var total=0
	var cost=0
	var colliders=0
	for p in r.parts:
		if not p is Dictionary or p.size()!=FIELDS.size() or not p.has_all(FIELDS): return false
		if not p.shape in SHAPES or not p.material in MATERIALS or not vec(p.at,-80,80) or not vec(p.size,.05,40) or not vec(p.step,-40,40): return false
		if not p.color is String or p.color.length()!=7 or not p.color.begins_with("#") or not p.color.substr(1).is_valid_hex_number(false): return false
		if not V.finite(p.copies,1,12) or int(p.copies)!=p.copies: return false
		total+=int(p.copies)
		if total>48: return false
		for n in [0,int(p.copies)-1]:
			for axis in 3:
				var center=p.at[axis]+p.step[axis]*n
				if absf(center)+p.size[axis]>120 or (axis==1 and center<0): return false
		var units=1
		if p.shape=="brick_wall": units=(mini(64,maxi(1,roundi(p.size[0]/.24)))+1)*mini(48,maxi(1,roundi(p.size[1]/.085)))+1
		if p.shape=="stairs": units=steps(p)
		cost+=units*int(p.copies)
		colliders+=(steps(p) if p.shape=="stairs" else 1)*int(p.copies)
		if cost>6000 or colliders>128: return false
	return true

static func steps(p):
	return clampi(roundi(p.size[1]/.18),2,12)

static func boxes(r):
	if not valid(r) or r.role=="adorno": return []
	var result=[]
	for p in r.parts:
		for i in int(p.copies):
			var x=p.at[0]+p.step[0]*i
			var y=p.at[1]+p.step[1]*i
			var z=p.at[2]+p.step[2]*i
			var w=p.size[0]
			var h=p.size[1]
			var d=p.size[2]
			if p.shape=="stairs":
				var count=steps(p)
				for j in count:
					var height=h*(j+1)/count
					result.append([x,y+height/2,z-d/2+d*(j+.5)/count,w,height,d/count])
			else: result.append([x,y+h/2,z,w,h,d])
	return result

static func wall(w=5.0,h=2.5,d=.24,color="#ad503b"):
	return {"kind":KIND,"label":"Muro de ladrillo","role":"sólido","parts":[{"shape":"brick_wall","at":[0,0,0],"size":[w,h,d],"color":color,"material":"brick","copies":1,"step":[0,0,0]}]}

static func compact(prompt=""):
	var q=prompt.to_lower()
	var simple_wall=("muro" in q or "pared" in q) and "ladrill" in q and not ("puerta" in q or "ventana" in q or "arco" in q or "junto" in q)
	var v={"type":"array","items":{"type":"number"},"minItems":3,"maxItems":3}
	var props={"shape":{"enum":["brick_wall"] if simple_wall else SHAPES},"at":v,"size":v,"color":{"type":"string","pattern":"^#[0-9a-fA-F]{6}$"},"material":{"enum":MATERIALS},"copies":{"type":"integer","minimum":1,"maximum":12},"step":v}
	var fields={"kind":{"enum":[KIND,"No compatible"]},"label":{"type":"string","maxLength":80},"role":{"enum":ROLES},"parts":{"type":"array","minItems":0,"maxItems":12,"items":{"type":"object","properties":props,"required":FIELDS,"additionalProperties":false}}}
	var guide="Diseña el modelo 3D solicitado con geometría declarativa. Nunca sustituyas el objeto por otro distinto. Si no puedes representarlo con estas formas, devuelve kind No compatible, label con el motivo, role adorno y parts []. Coordenadas Godot en metros: at=[x,base Y,z], size=[ancho,alto,profundidad], sin rotación. box caja, cylinder cilindro vertical, cone cono vertical, sphere elipsoide, brick_wall ladrillos alternados con juntas, stairs escalones que suben hacia +Z. Para puertas y ventanas combina pilares y dinteles dejando hueco. Material define aspecto PBR, color hexadecimal. copies repite la pieza con desplazamiento step=[x,y,z]; normalmente copies 1 y step [0,0,0]. Usa pocas piezas y medidas razonables. Ejemplo muro: "+JSON.stringify(wall())+". No escribas código."
	if simple_wall: guide+=" Este pedido requiere brick_wall, conserva el color y las medidas solicitadas; por defecto 5 x 2.5 x 0.24 m. role sólido y material brick."
	return {"guide":guide,"schema":{"type":"object","properties":fields,"required":fields.keys(),"additionalProperties":false},"decode":func(r):return {"ops":[{"tool":"model.generate","recipe":r}]},"min_tokens":1024}
