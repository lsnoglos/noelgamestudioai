extends RefCounted
## One-dimensional route distance and lateral road coordinates, in SI units.
const V=preload("res://runtime/validate.gd")
const BIOMES=["Ciudad","Campo","Costa","Volcanes"]
const PARTS=["Velocidad","Turbo","Frenado","Manejo","Motor","Recarga","Color","Pintura","Quitar óxido","Alerón"]
const CAPS=[12,10,10,10,10,8,7,1,1,1]
const COLORS=["#4aafaf","#fa5739","#42c4fe","#efb426","#b097f9","#eae8db","#303c52","#8acf70"]
const SETTINGS={"top":[45,260],"acceleration":[3,20],"braking":[8,50],"steer":[4,14],"engine":[.6,2]}
const COSTS=[1.0,.8,.6,.9,1.3,1.1,.35,2.0,3.5,2.8]
const C=preload("res://runtime/capsules.gd")
const Journey=preload("res://runtime/journey.gd")
var service=Journey.new()
var cost_factor=1.0
var config
var course
var car
var rng=RandomNumberGenerator.new()
var lane=0.0
var speed=0.0
var turn=0.0
var distance=0.0
var elapsed=0.0
var jump_y=0.0
var vertical=0.0
var jumps=0
var charge=0.0
var immune=0.0
var lives=3
var rivals=[]
var civilians=[]
var street_rng=RandomNumberGenerator.new()
var actors=[]
var fine_paid=0
var cooldown=0.0
var serial=0
var events=[]
var finished=false
var wallet={"money":0,"round":1,"parts":[0,0,0,0,0,0,0,0,0,0],"metres":0.0,"track":0,"runs":0}
var prefs={"auto":true,"tilt":false,"sensitivity":1.0,"dead":.1,"zero":0.0}
var path=""
var checkpoint={}

static func player(a):
	for o in a.objects:
		if o.role=="jugador" and not o.hidden: return o
	return {}

static func ranges(data,spec):
	if not data is Dictionary: return false
	for key in spec:
		if not V.finite(data.get(key),spec[key][0],spec[key][1]): return false
	return true

static func check(d,playable):
	var r=d.racing
	if not ranges(r,{"lives":[1,9],"fine":[0,10000],"reward":[1,10000],"price":[1,10000],"charge":[1,120],"hearts":[0,.5]}): return "Revisa la economía y los poderes"
	if not V.string_keys(r,["save_id","dog","obstacle"]) or not r.save_id.is_valid_hex_number(false) or r.save_id.length()!=16 or not r.get("workshop") is bool or not r.get("auto") is bool: return "Perfil de carreras inválido"
	if not r.get("traffic") is Array or r.traffic.is_empty() or r.traffic.size()>20: return "Selecciona vehículos de tráfico"
	for key in r.traffic+[r.dog,r.obstacle]:
		if not key is String or not d.assets.has(key): return "Falta un modelo de carretera"
	for a in d.levels:
		if a.depth<64 or a.objects.size()>800: return "Módulo de carretera de al menos 64 m y hasta 800 objetos"
		if not ranges(a.get("course"),{"length":[200,50000],"traffic":[.25,3],"bends":[0,2],"seed":[0,1e8]}) or not a.course.get("biome") in BIOMES: return "Revisa el circuito "+a.name
		var o=player(a)
		if not o and not playable: continue
		if not o or not ranges(o.components,SETTINGS) or not o.get("paint","") is String or not o.get("paint","").is_valid_html_color(): return "Asigna un automóvil conducible en "+a.name
	return ""

func setup(d,save_path):
	config=d.racing
	path=save_path
	prefs.auto=config.auto
	if not path or not FileAccess.file_exists(path): return
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()>8192: return
	var data=JSON.parse_string(file.get_as_text())
	if not ranges(data,{"money":[0,1e10],"round":[1,1e6],"metres":[0,1e12],"track":[0,d.levels.size()-1],"runs":[0,1e8]}): return
	if not data.get("parts") is Array or data.parts.size()!=CAPS.size(): return
	for i in CAPS.size():
		if not V.finite(data.parts[i],0,CAPS[i]) or int(data.parts[i])!=data.parts[i]: return
	for k in wallet: wallet[k]=data[k]
	var recent=data.get("checkpoint")
	if ranges(recent,{"distance":[0,50000],"lives":[1,100000],"lane":[-1000,1000],"charge":[0,1],"jumps":[0,3],"elapsed":[0,1e7]}): checkpoint=recent
	var options=data.get("controls")
	if ranges(options,{"sensitivity":[.2,4],"dead":[0,.5],"zero":[-2,2]}) and options.get("auto") is bool and options.get("tilt") is bool:
		for k in prefs: prefs[k]=options[k]

func save():
	if not path: return
	# The ten slots are stable. Alpha 6 acceleration levels already occupy slot 1.
	var data=wallet.duplicate(true)
	data.power_version=2
	data.controls=prefs
	data.checkpoint=checkpoint
	var f=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f: return
	f.store_string(JSON.stringify(data))
	f.close()
	if DirAccess.rename_absolute(path+".tmp",path)!=OK: push_warning("No se pudo guardar el taller")

func suspend():
	if finished or lives<=0: checkpoint={}
	else:
		checkpoint={"distance":distance,"lane":lane,"lives":lives,"charge":charge,"jumps":jumps,"elapsed":elapsed,"speed":speed,"jump_y":jump_y,"vertical":vertical}
		checkpoint.merge(service.snapshot())
	save()

func resume(a,index):
	var recent=checkpoint
	start(a,index,0,false)
	if recent and recent.distance<a.course.length:
		distance=recent.distance
		elapsed=recent.elapsed
		service.restore(recent)
		lane=clampf(recent.lane,-5.25,service.limit(distance))
		if service.active>=0 and (absf(distance-service.stops[service.active].at)>Journey.HALF_BAY or lane<=service.side): service.active=-1
		if V.finite(recent.get("speed"),0,150): speed=recent.speed
		if V.finite(recent.get("jump_y"),0,6) and V.finite(recent.get("vertical"),-15,15):
			jump_y=recent.jump_y
			vertical=recent.vertical
		lives=int(recent.lives)
		charge=recent.charge
		jumps=int(recent.jumps)
		immune=1.8
	suspend()

func bind_area(a):
	service.bind(a)
	civilians.clear()
	car=player(a).duplicate(true)
	car.components.steer*=C.read(a,"drive",1)
	course=a.course.duplicate()
	course.traffic=clampf(course.traffic*C.read(a,"traffic",1),.25,3)
	cost_factor=C.read(a,"garage",1)

func start(a,index,seed_value=0,persist=true):
	checkpoint={}
	bind_area(a)
	wallet.track=index
	wallet.runs+=1
	rng.seed=int(seed_value) if seed_value else int(course.seed)+int(wallet.runs)*1237
	street_rng.seed=rng.seed+28443
	lane=clampf(car.x,-5.2,5.2)
	distance=0.0
	elapsed=0.0
	speed=0.0
	turn=0.0
	lives=int(config.lives)
	immune=0.0
	charge=0.0
	jumps=0
	jump_y=0.0
	vertical=0.0
	finished=false
	actors=[]
	events=[]
	cooldown=.45
	if persist: save()

func price(i):
	return maxi(1,roundi(config.price*cost_factor*COSTS[i]*pow(1.68,wallet.parts[i])))

func buy(i):
	if i==1 and not "boost" in service.enabled: return false
	if not config.workshop or i<0 or i>=CAPS.size() or wallet.parts[i]>=CAPS[i] or wallet.money<price(i): return false
	wallet.money-=price(i)
	wallet.parts[i]+=1
	save()
	return true

func level():
	return mini(35,int(wallet.round)+int(distance/750)+int(elapsed/120)+int(wallet.parts[0]/3))

func max_speed():
	return (car.components.top+8*wallet.parts[0])/3.6

func boost():
	if finished or not service.boost(): return false
	events.append("turbo")
	return true

func purchase(index):
	if not service.purchase(wallet,index): return false
	suspend()
	return true

func leave_stop():
	if service.active<0: return
	service.leave()
	turn=0
	immune=maxf(immune,2)
	suspend()

func curve(at):
	var phase=fmod(course.seed*.07,TAU)
	var scale=course.bends*(1+.015*minf(12,wallet.round-1))
	return scale*(9*sin(at*.018+phase)+3*sin(at*.033+phase*.4)+1.7*sin(at*.052+phase*2))

func angle(at):
	return -atan((curve(at+1)-curve(at-1))*.5)

func jump():
	if service.active>=0 or jumps<=0 or jump_y>0 or vertical!=0 or finished: return false
	jumps-=1
	vertical=10.8
	events.append("salto")
	if not jumps: charge=0
	return true

func add_actor(kind,x,ahead,v,bonus=false):
	serial+=1
	var obj={"id":serial,"x":x,"z":ahead,"speed":v,"kind":kind,"heart":bonus,"passed":false,"asset":config.traffic[rng.randi_range(0,config.traffic.size()-1)]}
	if kind!="car": obj.asset=config.dog if kind=="dog" else config.obstacle
	actors.append(obj)
	return obj

func spawn():
	var n=level()
	var kind=rng.randf()
	var slot=rng.randi_range(-1,1)*3.9+rng.randf_range(-.48,.48)
	var v=11+minf(15,n*.65)
	# Pairs occupy only the outside lanes. Keep the centre open and allow extra reaction time.
	var s=maxf(108,(speed+v)*1.44)
	var pair=n>=6 and kind>1.0-minf(.28,(n-5)*.012)
	if pair:
		for side in [-1,1]:
			add_actor("car",3.9*side+rng.randf_range(-.42,.42),s,v,rng.randf()<config.hearts)
	elif kind<.065:
		add_actor("dog",-7.4,clampf(speed*1.95,35,146),0)
	elif kind<.11+minf(.12,n*.006):
		add_actor("cone",slot,s,0)
	else:
		add_actor("car",slot,s,v,rng.randf()<config.hearts)
	cooldown=maxf(.92,(2.65-.062*n)/course.traffic)
	if pair: cooldown+=.48
	elif actors.back().kind!="car": cooldown+=1.65

func brake_distance():
	return speed*speed/(2*(car.components.braking+wallet.parts[2]*2.4))

# Keep pedestrian scheduling independent of traffic and the stream of bonus cars.
func add_civil(x,ahead,will_cross):
	serial+=1
	var o={"id":serial,"kind":"civil","x":x,"z":ahead,"walk":0.0,"direction":1 if serial%2 else -1,"pending":will_cross,"cross":0,"charged":false}
	civilians.append(o)
	return o

func walk(dt):
	if not "walkers" in service.enabled: return
	if distance>=service.next_actor:
		var at=distance+202
		service.next_actor=distance+street_rng.randf_range(29,53)
		if at<course.length and service.gap(at)>77:
			add_civil((service.side+1.18)*(-1 if street_rng.randf()<.5 else 1),202,street_rng.randf()<service.cross_rate)
	for o in civilians.duplicate():
		var prev=o.z
		o.z-=speed*dt
		if o.pending and speed>5 and o.z<=maxf(30,speed*2.65):
			o.pending=false
			if o.z>=maxf(23,speed*2.25):
				o.cross=-signf(o.x)
				events.append("cruce")
		gait(o,dt,service.side)
		if o.z< -15 or service.gap(distance+o.z)<46 or o.z>225:
			civilians.erase(o)
		elif o.z<=2.34 and prev>=-2.34 and absf(lane-o.x)<1.25 and jump_y<1.7 and speed>.1:
			impact(o)
			civilians.erase(o)

static func gait(o,dt,edge):
	if o.cross:
		o.x+=o.cross*3.35*dt
		o.walk+=dt*13
		if o.x*o.cross>=edge+1.18: o.cross=0
	else:
		o.z+=o.direction*dt*1.25
		o.walk+=dt*7

func impact(o):
	if o.kind=="civil":
		if o.charged: return
		o.charged=true
		fine_paid=mini(wallet.money,int(service.enabled.walkers))
		wallet.money-=fine_paid
		events.append("peatón")
		save()
	elif o.kind=="dog":
		wallet.money=maxi(0,wallet.money-int(config.fine))
		events.append("perro")
		save()
	elif immune<=0:
		lives-=1
		immune=1.8
		speed*=.38
		events.append("impacto")
		if lives<=0:
			finished=true
			checkpoint={}
			events.append("derrota")
			save()

func advance(dt,steering,accelerate,brake,shared=false):
	if finished or service.active>=0: return
	elapsed+=dt
	immune=maxf(0,immune-dt)
	var c=car.components
	var parts=wallet.parts
	var boosting=service.boost_left>0 and not brake
	var accel=c.acceleration*(c.engine+parts[4]*.045)
	var limit=max_speed()
	if boosting:
		limit+=service.extra
		accel=accel*1.75+service.extra/service.duration
		accelerate=true
	if service.tick(dt,parts[1]): events.append("turbo listo")
	var stop=c.braking+parts[2]*2.4
	var rate=stop if brake else (accel if accelerate else 3.1)
	if speed>limit and not brake: rate=maxf(5.0,service.extra/1.65)
	speed=move_toward(speed,limit if accelerate and not brake else 0.0,dt*rate)
	turn=move_toward(turn,clampf(steering,-1,1),dt*(7+parts[3]))
	var travelled=minf(speed*dt,course.length-distance)
	distance+=travelled
	wallet.metres+=travelled
	lane=clampf(lane+turn*dt*(c.steer+.41*parts[3]),-5.25,service.limit(distance))
	if service.consume(travelled):
		finished=true
		checkpoint={}
		events.append("agotamiento")
		save()
		return
	if service.parking(dt,distance,lane,speed,jump_y==0 and vertical==0,brake):
		events.append("estacionado")
		suspend()
		return
	if not jumps:
		charge=minf(1,charge+dt*(1+parts[5]*.15)/config.charge)
		if charge==1:
			jumps=3
			events.append("carga")
	if vertical or jump_y:
		vertical-=22*dt
		jump_y+=vertical*dt
		if jump_y<=0:
			vertical=0.0
			jump_y=0.0
			events.append("caída")
	if shared: return
	walk(dt)
	cooldown-=dt
	if cooldown<=0 and speed>1:
		if actors.is_empty() or actors.back().z<60 and actors.back().kind=="car": spawn()
		elif actors.back().kind!="car" and actors.back().z<0: spawn()
	for o in actors.duplicate():
		var prev=o.z
		o.z-=(speed+o.speed)*dt
		if o.kind=="dog":
			o.x+=3.8*dt
			if o.x>8:
				actors.erase(o)
				continue
		if encounter(o,prev):
			actors.erase(o)
			if finished: return
		if o.z< -12: actors.erase(o)
	finish_line()

# Collision and passing are per driver, regardless of who owns the traffic.
func encounter(o,prev):
	var dx=absf(o.x-lane)
	var length=3.85 if o.kind=="car" else 2.35
	if not o.passed and o.z<=length and prev>=-length and jump_y<1.35 and dx<(1.84 if o.kind=="car" else 1.29):
		impact(o)
		return true
	if o.z< -length and not o.passed:
		o.passed=true
		if o.kind=="car" and o.get("close",false) and immune<=0:
			wallet.money+=int(config.reward)
			events.append("premio")
			if o.heart:
				lives+=1
				events.append("vida")
			save()
	if prev>=0 and o.z<0: o.close=dx>=1.84 and dx<3.18 and jump_y<.28 and speed>2
	return false

func finish_line():
	if distance>=course.length:
		finished=true
		checkpoint={}
		wallet.round+=1
		wallet.money+=100+10*level()
		events.append("victoria")
		save()
