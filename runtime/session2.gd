extends RefCounted
## Pure game state. All power timers and checkpoints belong to the current play session.
var flow=preload("res://runtime/progression.gd").new()
var health=0
var lives=0
var score=0
var keys=0
var coins=0
var round_no=1
var diff
var powers={}
var invincible=0.0
var multiplier=1.0
var checkpoint=Vector2.ZERO
var events=[]
var notice=""
var hint_time=0.0
var audio
var d

func start(data,sound,difficulty,number):
	d=data
	audio=sound
	diff=d.difficulties[difficulty]
	health=int(diff.health)
	lives=int(diff.lives)
	round_no=number
	multiplier=1.0+d.progression.growth*minf(number-1,d.progression.cap-1)

func inform(text):
	notice=text
	hint_time=1.65

func fx(key):
	audio.play(d.sounds.get(key,key))

func values():
	return {"salud":health,"vidas":lives,"puntos":score,"inventario":coins,"poderes":powers.size()}

func event(trigger,dt=0.0):
	if trigger!="temporizador": events.append(trigger)
	if events.size()>50: events.pop_front()
	for r in flow.evaluate(d,trigger,values(),dt):
		match r.action:
			"inventario": coins=maxi(0,coins+int(r.value))
			"poder": powers["escudo"]={"time":maxf(.1,r.value),"boost":1.0,"hits":1}
			"puntos": score+=int(roundf(r.value*diff.points))
			"curar": health=clampi(health+int(r.value),0,int(diff.health))
			"vidas": lives=maxi(lives+int(r.value),0)
			"mensaje": inform(r.message)
			"sonido": fx(r.sound)

func tick(dt):
	event("temporizador",dt)
	invincible=maxf(0,invincible-dt)
	hint_time-=dt
	for k in powers.keys():
		if powers[k].time>0:
			powers[k].time-=dt
			if powers[k].time<=0: powers.erase(k)

func pickup(o):
	var c=o.components
	match o.role:
		"moneda":
			coins+=1
			score+=int(c.get("extra",0))
			event("recoger")
		"salud":
			health=mini(int(diff.health),health+int(c.get("extra",0)))
			event("salud")
		"llave": keys+=1
		"vida": lives+=int(c.get("count",1))
		"bandera": checkpoint=Vector2(o.x,o.y-20)
		"escudo","velocidad","doble","vuelo","pulso":
			powers[o.role]={"time":c.get("duration",0),"boost":c.get("boost",1.35),"hits":c.get("hits",3)}
			event("poder")
		_: return false
	if o.role!="moneda": inform(o.label)
	fx("cura" if o.role=="salud" else "premio")
	return true

func hurt(value,fall=false):
	if not fall:
		if invincible>0: return false
		if powers.has("escudo"):
			powers.escudo.hits-=1
			if powers.escudo.hits<=0: powers.erase("escudo")
			invincible=.55
			fx("impacto")
			return false
		health=maxi(0,health-maxi(1,int(value*diff.damage*multiplier)))
		event("colisión")
		event("daño")
		invincible=1.15
		fx("daño")
	if health>0 and not fall: return false
	lives-=1
	health=int(diff.health) if lives>0 else 0
	invincible=2.0
	return true
