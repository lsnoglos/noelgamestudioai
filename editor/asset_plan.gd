extends RefCounted
# A local llama.cpp registry. Structured data only, no script or path fields.
const SHAPES=["torno","tubo","caja","elipsoide"]
const FINISH=["paint","slate","brass","steel","enamel","rubber","wood","stone","glow","glass","rust","leaf"]
const JOINTS=["fijo","giro","bisagra"]
const TAGS={
	"king":["rey de ajedrez","pieza de ajedrez","rey","chess king"],
	"knight":["caballero medieval","caballero articulado","knight","guerrero medieval"],
	"zombie":["zombi","zombie","infectado","muerto viviente"],
	"tank":["tanqueta","tanque","blindado de orugas","carro de combate"],
	"robot":["robot","autómata","androide"],
	"tree":["árbol incendiado","arbol quemado","árbol parcialmente incendiado","árbol en llamas"],
	"wreck":["automóvil carbonizado","auto carbonizado","carro quemado","vehículo abandonado","coche calcinado"],
	"stretcher":["camilla","camilla de hospital","camilla oxidada"],
	"colonial":["casa colonial","vivienda colonial","casa nicaragüense"],
	"cathedral":["catedral de león","catedral de leon","catedral"]}
const WORDS=[["automovil","auto","vehiculo","carro","coche"],["abandonado","oxidado","carbonizado","calcinado","quemado"],["arbol","planta"],["zombi","zombie","infectado"],["caballero","guerrero","knight"],["camilla","litera"],["casa","vivienda"],["robot","androide","automata"],["tanque","tanqueta","blindado"]]
var tools={}
var parent_plan={}
var part_index=-1

static func clean(s):
	s=s.to_lower()
	for i in 5: s=s.replace("áéíóú"[i],"aeiou"[i])
	for k in [".",",",";",":","-","/","\n","¿","?"]: s=s.replace(k," ")
	return " ".join(s.split(" ",false))

static func tokens(s):
	var keys=[]
	for token in clean(s).split(" ",false):
		if token.length()<3 or token in ["una","con","para","del","quiero","genera","modelo","objeto","hacer","crea"]: continue
		var stem=token.trim_suffix("s")
		for group in WORDS:
			if stem in group: stem=group[0]; break
		if not stem in keys: keys.append(stem)
	return keys

static func score(q,label):
	var terms=tokens(q)
	var index=tokens(label)
	var count=0
	for word in terms:
		if word in index: count+=1
	return count

static func identify(prompt):
	var s=" "+clean(prompt)+" "
	for kind in TAGS:
		for name in TAGS[kind]:
			if " "+clean(name)+" " in s: return kind
	var t=tokens(prompt)
	if "automovil" in t and "abandonado" in t: return "wreck"
	return ""

static func valid(plan):
	if not plan is Dictionary or plan.size()!=2 or not plan.get("label") is String or plan.label.strip_edges().is_empty() or plan.label.length()>72: return false
	if not plan.get("parts") is Array or plan.parts.size()<1 or plan.parts.size()>24: return false
	for part in plan.parts:
		if not part is Dictionary or part.size()!=7 or not part.get("shape") in SHAPES or not part.get("finish") in FINISH or not part.get("joint") in JOINTS: return false
		if not part.get("name") is String or part.name.is_empty() or part.name.length()>35: return false
		if not part.get("path") is Array or part.path.size()<2 or part.path.size()>14: return false
		for a in [part.get("center"),part.get("size")]+part.path:
			if not a is Array or a.size()!=3: return false
			for x in a:
				if typeof(x) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(x) or absf(x)>32: return false
		if part.size.any(func(x):return x<.01): return false
		if part.shape=="torno":
			var z=-33
			for pair in part.path:
				if pair[0]<.002 or pair[1]<=z: return false
				z=pair[1]
	return true

func context(_d,_i,_s): return {}
func schema(_d,_p): return {}
func compact(_d,_i,_q):
	var triplet={"type":"array","minItems":3,"maxItems":3,"items":{"type":"number","minimum":-32,"maximum":32}}
	var fields={"name":{"type":"string","maxLength":35},"shape":{"enum":SHAPES},"center":triplet,"size":triplet,"finish":{"enum":FINISH},"joint":{"enum":JOINTS},"path":{"type":"array","minItems":2,"maxItems":14,"items":triplet}}
	var cap=1 if part_index>=0 else 24
	var spec={"type":"object","properties":{"label":{"type":"string","maxLength":72},"parts":{"type":"array","minItems":1,"maxItems":cap,"items":{"type":"object","properties":fields,"required":fields.keys(),"additionalProperties":false}}},"required":["label","parts"],"additionalProperties":false}
	var guide="Diseña un modelo 3D original y proporcionado por piezas. Metros XYZ, Z arriba, frente hacia -Y, suelo Z=0. center es el centro o pivote global. size debe ser positiva, mínimo 0.01. torno: path es perfil local [radio positivo,altura creciente,0]. tubo: path son puntos locales de una curva, size[0] es diámetro. caja y elipsoide: dimensiones completas y path [[0,0,0],[0,0,1]]. giro sobre Z, bisagra sobre X. Usa fijo salvo movimiento solicitado. Sin código. Prioriza silueta y pocas piezas."
	if part_index>=0:
		guide+=" Reemplaza solo esta pieza y devuelve una única pieza. Original: "+JSON.stringify(parent_plan.parts[part_index])
	return {"guide":guide,"schema":spec,"decode":func(value):return {"asset_design":value},"min_tokens":2048}
