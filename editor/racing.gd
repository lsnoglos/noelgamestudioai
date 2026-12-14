extends RefCounted
## Shared by Home, the inspector, NLS builder and the local model's registry.
const M=preload("res://runtime/model.gd")
const Road=preload("res://runtime/drive.gd")
const C=preload("res://runtime/capsules.gd")
const LAND=["#667580","#78a650","#e4c792","#5b4650"]

static func create(title="Noel Racing — De chatarra a leyenda"):
	var d=M.create(title)
	d.genre="Carreras arcade"
	d.style="Carretera 3D"
	d.goal="Esquiva el tráfico, gana dinero y restaura tu clásico."
	d.assets=M.read("res://assets/roadkit.json")
	var kit=M.read("res://assets/kit.json")
	for key in ["cedro","roble","ceiba","ambar","cabana","roca","mata"]: d.assets[key]=kit[key]
	d.assets.merge(M.read("res://assets/avenue.json"),true)
	d.levels=[]
	d.rules=[]
	d.graphics.width=720
	d.graphics.height=1280
	preload("res://runtime/quality.gd").profile(d.graphics,"Equilibrado")
	d.menu.accent="#ffcc55"
	d.menu.lose="Game Over"
	d.tempo=164
	d.racing={"save_id":d.id,"traffic":["classic","coupe"],"dog":"pup","obstacle":"cone","lives":3,"fine":150,"reward":35,"workshop":true,"price":60,"charge":16.0,"hearts":.09,"auto":true}
	for i in 4: circuit(d,Road.BIOMES[i],2400+500*i,(95+8*i)/100.0)
	return d

static func car(d,a,asset,speed):
	if not asset in d.assets: return false
	var vehicle=Road.player(a)
	if not vehicle:
		vehicle=M.instance(asset,d.assets[asset],0,0)
		M.set_role(vehicle,"jugador")
		a.objects.append(vehicle)
	vehicle.asset=asset
	vehicle.label=d.assets[asset].label
	vehicle.components.merge({"acceleration":8.0,"braking":18.0,"steer":6.6,"engine":1.0},false)
	vehicle.components.top=speed
	if not vehicle.has("paint"): vehicle.paint="#4aafaf"
	return true

static func prop(d,a,key,x,z,scale=1.0):
	var item=M.instance(key,d.assets[key],x,z)
	item.scale=scale
	item.angle=90 if x<0 else -90
	if key=="lamp": item.angle=0 if x<0 else 180
	a.objects.append(item)
	return item

static func circuit(d,theme,length_m,traffic):
	if not d.has("racing") or theme not in Road.BIOMES: return false
	var n=Road.BIOMES.find(theme)
	var a=M.level(theme)
	a.width=128
	a.depth=180
	a.road=true
	a.road_width=13
	a.ground=LAND[n]
	a.course={"biome":theme,"length":length_m,"traffic":traffic,"bends":.85+n*.14,"seed":1700+d.levels.size()*7919}
	car(d,a,"classic",126)
	for i in 10:
		var z=i*18-84
		for side in [-1,1]:
			if n==2 and side>0: continue
			if n==0:
				prop(d,a,["hotel","tower","cabana","tower","hotel"][posmod(i+side,5)],16*side,z,.88+(i%3)*.08)
				prop(d,a,"lamp" if i%2 else "cedro",8.7*side,z,.93)
			else:
				prop(d,a,["cedro","roble","ceiba","ambar","roca"][posmod(3*i+side,5)] if n!=3 else "roca",(10+i%4)*side,z,.68+(i%3)*.37)
				if n==1 and i%3==1: prop(d,a,"cabana",21*side,z,1.22)
				if i%3==0: prop(d,a,"volcan" if n==3 else "hill",46*side,z,.8+posmod(i+side,3)*.29)
	for key in ["drive","garage","traffic","surface","reflections"]: C.install(d,a,key)
	C.install(d,a,"light",[21,14.6,10.0,17.59][n])
	C.install(d,a,"fog",[.004,.0023,.0021,.005][n])
	if n==0:
		C.install(d,a,"city",6)
		C.install(d,a,"rain",.76)
	if n==2: C.install(d,a,"water",1.35)
	d.levels.append(a)
	return true

static func change(d,a,op):
	if not d.has("racing"): return false
	match op.tool:
		"race.circuit": return circuit(d,op.biome,op.length,op.traffic)
		"race.vehicle": return car(d,a,op.asset,op.top)
		"race.paint":
			var o=Road.player(a)
			if not o or o.locked or not op.color.is_valid_html_color(): return false
			o.paint=op.color
		"race.traffic": a.course.traffic=op.value
		"race.workshop":
			d.racing.workshop=true
			d.racing.price=op.price
		"race.trees":
			if not op.asset in d.assets or d.assets[op.asset].role!="árbol": return false
			for i in int(op.count): prop(d,a,op.asset,-11-i%3,a.depth*((i+.5)/op.count-.5))
		_: return false
	return true

static func inspector(p):
	var ui=preload("res://editor/ui.gd")
	var a=p.a
	var d=p.d
	var app=p.app
	var vehicle=Road.player(a)
	p.section("Circuito · "+a.course.biome)
	p.line("Nombre","area","name",a.name)
	p.text("Este módulo se repite a lo largo del recorrido. Edita la decoración en planta o en 3D.")
	for t in [["Recorrido (m)","length",200,50000,50],["Tráfico ×","traffic",.25,3,.05],["Curvas","bends",0,2,.05],["Semilla","seed",0,100000000,1]]:
		p.number(t[0],"course",t[1],a.course[t[1]],t[2],t[3],t[4])
	p.color_field("Terreno","area","ground",a.ground)
	p.section("Vehículo de esta pista")
	var cars=d.racing.traffic
	var labels=cars.map(func(k):return d.assets[k].label)
	ui.choice(p.body,labels,vehicle.label if vehicle else "",func(v):
		var op={"tool":"race.vehicle","asset":cars[labels.find(v)],"top":vehicle.components.top if vehicle else 126}
		var copy=d.duplicate(true)
		change(copy,copy.levels[app.idx],op)
		app.commit(copy,"Automóvil asignado"))
	if vehicle:
		p.color_field("Color base","vehicle","paint",vehicle.paint)
		for k in Road.SETTINGS:
			var label={"top":"Máxima (km/h)","acceleration":"Aceleración","braking":"Frenado","steer":"Manejo","engine":"Motor"}[k]
			p.number(label,"drivetrain",k,vehicle.components[k],Road.SETTINGS[k][0],Road.SETTINGS[k][1],.1)
	p.section("Economía y poderes")
	for t in [["Vidas","lives",1,9,1],["Premio ($)","reward",1,10000,1],["Veterinario ($)","fine",0,10000,1],["Precio base ($)","price",1,10000,1],["Recarga (s)","charge",1,120,1],["Corazones","hearts",0,.5,.01]]:
		p.number(t[0],"racing",t[1],d.racing[t[1]],t[2],t[3],t[4])
	ui.check(p.body,"Acelerar al iniciar",d.racing.auto,func(v):p.update("racing","auto",v))
	p.section("Añadir circuito")
	for theme in Road.BIOMES:
		p.button("+ "+theme,func():
			var copy=d.duplicate(true)
			circuit(copy,theme,a.course.length,a.course.traffic)
			app.commit(copy,"Circuito añadido")
			if app.db.data.levels.size()==copy.levels.size(): app.switch_level(copy.levels.size()-1))
