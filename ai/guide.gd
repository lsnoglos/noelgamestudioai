extends RefCounted
## The creation dialog and local inference use the same finite template library.
const M=preload("res://runtime/model.gd")
const R=preload("res://editor/racing.gd")
const P=preload("res://editor/platforms.gd")
const C=preload("res://runtime/capsules.gd")
const Q=preload("res://runtime/quality.gd")
const TITLES=["Noel Racing","Bosque abandonado","Noel Adventure","Fortaleza"]
const CAST=[["classic","coupe"],["knight","mage","barbarian","rogue_hooded"],["yellow","pink","beige","green","purple"],["yellow","pink","beige","green","purple"]]
const LABELS=[["Clásico 79","Cometa GT deportivo"],["Caballero","Mago","Bárbaro","Pícaro"],["Amarillo","Rosa","Beige","Verde","Morado"],["Amarillo","Rosa","Beige","Verde","Morado"]]
const EXTRAS=["rain","fog","cycle","forest","city","traffic","reflections","wet"]
var tools={}
func context(_d,_i,_s): return {}
func schema(_d,_q): return {}

static func compact(d,_index,_prompt):
	var flat=d.mode=="2D"
	var options=TITLES.slice(2) if flat else TITLES.slice(0,2)
	var actors={}
	var terms=_prompt.to_lower().replace(","," ").replace("."," ").split(" ",false)
	var matches=[]
	for name in options:
		var i=TITLES.find(name)
		for j in LABELS[i].size():
			var title=LABELS[i][j]
			actors[title]=CAST[i][j]
			if Array(title.to_lower().split(" ")).any(func(word):return word.length()>=4 and word in terms) and not title in matches: matches.append(title)
	var props={"template":{"enum":options+["Sin soporte"]},"actor":{"enum":matches if matches else actors.keys()}}
	var legend={}
	if not flat:
		props.hour={"type":"integer","minimum":0,"maximum":23}
		props.effects={"type":"array","items":{"enum":EXTRAS},"maxItems":6}
		props.profile={"enum":Q.OPTIONS.slice(0,4)}
		for key in EXTRAS: legend[key]=C.spec(key).name
	var names={}
	for name in options:
		var i=TITLES.find(name)
		names[name]=LABELS[i]
	var guide="Selecciona una base jugable y un actor de esa base. Devuelve JSON. "+JSON.stringify(names)+". "
	if flat: guide+="Noel Adventure tiene plataformas, bosque y fortaleza. Fortaleza tiene un nivel de plataformas."
	else: guide+="Noel Racing es conducción de automóviles. Bosque abandonado es aventura a pie. Hora 0-23. Efectos adicionales sin repetir "+JSON.stringify(legend)+". traffic solo en carreras. Perfiles "+JSON.stringify(Q.OPTIONS.slice(0,4))+"."
	guide+=" Si el género o una mecánica esencial no están disponibles, elige Sin soporte."
	return {"schema":{"type":"object","properties":props,"required":props.keys(),"additionalProperties":false},"guide":guide,"decode":func(result):
		result.actor=actors.get(result.get("actor"),"")
		return result}

static func build(mode,plan,settings):
	var i=TITLES.find(plan.get("template",""))
	if i<0 or (mode=="2D")!=(i>=2) or not plan.get("actor") in CAST[i]: return {}
	var d
	match i:
		0: d=R.create()
		1: d=M.read("res://examples/Bosque.noel")
		2: d=M.read("res://examples/NoelAdventure.noel")
		3:
			d=P.create("Fortaleza")
			P.build(d,0,"Fortaleza")
	d.id=M.uid()
	d.created=Time.get_datetime_string_from_system(true)
	if i==0: d.racing.save_id=d.id
	if settings.name.strip_edges(): d.name=settings.name.strip_edges().left(80)
	if settings.idea: d.description=settings.idea.left(600)
	if settings.platform!="Automático": d.platforms=[settings.platform]
	if settings.orientation!="Automático":
		var vertical=settings.orientation=="Vertical"
		d.graphics.width=720 if vertical else 1280
		d.graphics.height=1280 if vertical else 720
	for a in d.levels:
		for o in a.objects:
			if o.role!="jugador": continue
			if i==0:
				R.car(d,a,plan.actor,o.components.top)
			else:
				o.asset=plan.actor
				o.label=d.assets[o.asset].label
	if mode=="3D":
		var quality=settings.quality if settings.quality!="Automático" else plan.get("profile","Equilibrado")
		if not Q.profile(d.graphics,quality): return {}
		var a=d.levels[0]
		if plan.has("hour") and not C.install(d,a,"light",plan.hour): return {}
		if not plan.get("effects",[]) is Array: return {}
		for key in plan.get("effects",[]):
			if not key in EXTRAS or not C.install(d,a,key): return {}
	elif settings.quality!="Automático":
		d.menu.accent={"Menta":"#62efbe","Ámbar":"#ffcc55","Coral":"#ff7459"}[settings.quality]
	if M.check(d,true): return {}
	return d
