extends RefCounted
## Simulation only. No file or rendering calls.
const T=preload("res://runtime/tableau.gd")
signal cue(key)
signal changed(index)
var doc={}
var scene
var level=0
var mode="intro"
var hero
var exit
var count=0
var ammo=10
var recovery=0.0
var cooldown=0.0
var invincible=0.0
var bolt=[]
var effects=[]
var leap=0.0
var elapsed=0.0
var grab=0.0
var index=0
var combo=[KEY_A,KEY_D,KEY_J]
var notice=""
var duration=0.0
var points=0

func begin(d,i):
	doc=d
	load_stage(i)

func load_stage(i):
	level=i
	scene=doc.levels[i].set.duplicate(true)
	mode="intro"
	elapsed=0
	grab=0
	count=0
	points=0
	bolt.clear()
	effects.clear()
	leap=0
	cooldown=0
	duration=0
	recovery=0
	invincible=0
	ammo=10
	for o in scene.cast:
		o.life=o.hp
		o.walk=0.0
		o.strike=0.0
		o.flash=0.0
		o.sleep=0.0
		o.dir=1 if o.type==0 else -1
		o.jump=0.0
		if o.type==0: hero=o
		elif o.type<5: count+=1
		elif o.type==12: exit=o

func press(key):
	if key in [KEY_P,KEY_ESCAPE] and mode in ["fight","pause"]:
		mode="pause" if mode=="fight" else "fight"
		return
	if mode!="fight":
		if key not in [KEY_ENTER,KEY_SPACE,KEY_J]: return
		match mode:
			"intro","pause": mode="fight"
			"lost": load_stage(level); mode="fight"
			"won":
				load_stage(level+1)
				changed.emit(level)
			"end": load_stage(0)
		return
	if grab>0:
		if key==combo[index]:
			index+=1
			if index==3:
				grab=0
				invincible=1.5
				cue.emit("shield_hit")
				for f in scene.cast:
					if f.type>0 and f.type<5 and absf(hero.x-f.x)<100: f.x=clampf(f.x-f.dir*122,45,T.W-45)
		else: index=0
	elif key in [KEY_UP,KEY_W] and hero.jump<=0:
		leap=585
		cue.emit("salto")
	elif key==KEY_K and cooldown<=0:
		if ammo>=3: shoot(true)
		else: tell("El arco necesita 3 cargas")
	elif key in [KEY_J,KEY_SPACE] and cooldown<=0: shoot(false)

func tell(text):
	notice=text
	duration=1.4

func spark(o,kind):
	effects.append({"x":o.x,"y":o.y-o.jump-65,"age":0.0,"kind":kind})

func shoot(arc):
	if ammo<=0: return
	ammo-=3 if arc else 1
	cooldown=.56 if arc else .21
	hero.strike=.135
	var nearest=701
	var aim=hero.y-94-hero.jump
	for o in scene.cast:
		var dx=o.x-hero.x
		if o.type>0 and o.type<5 and absf(dx)<nearest:
			nearest=absf(dx)
			aim=o.y-.55*T.dimensions(o).y
			hero.dir=signf(dx) if dx else 1
	bolt.append({"x":hero.x+hero.dir*12,"y":hero.y-94-hero.jump,"vy":(aim-(hero.y-94-hero.jump))*955/maxf(60,nearest),"target":aim,"speed":hero.dir*955,"kind":2 if arc else 1,"ttl":.84})
	cue.emit("energy_nova" if arc else "energy_plasma")

func hurt(n):
	if invincible>0: return
	invincible=.95
	hero.life-=n
	hero.flash=.18
	cue.emit("daño")
	if hero.life<=0:
		mode="lost"
		cue.emit("derrota")

func strike(o,n,kind):
	o.flash=.13
	o.life-=n
	spark(o,kind)
	if o.life<=0:
		count-=1
		points+=1
		scene.cast.erase(o)
		cue.emit("cura" if scene.cure else "impacto")
	elif kind==2: o.sleep=.7

func tick(dt,axis,firing):
	if mode!="fight": return
	elapsed+=dt
	cooldown-=dt
	invincible-=dt
	duration-=dt
	recovery+=dt
	if recovery>=.48:
		ammo=mini(10,ammo+1)
		recovery=0
	if grab>0:
		grab-=dt
		if grab<=0: hurt(2)
		return
	if axis:
		hero.dir=axis
		hero.x=clampf(hero.x+axis*hero.speed*dt,45,T.W-45)
		hero.walk+=dt*11
	else: hero.walk=0
	leap-=dt*1480
	hero.jump=maxf(0,hero.jump+leap*dt)
	if not hero.jump: leap=0
	if firing and cooldown<=0: shoot(false)
	for e in effects.duplicate():
		e.age+=dt
		if e.age>.42: effects.erase(e)
	for o in scene.cast.duplicate():
		o.flash-=dt
		o.strike-=dt
		var dx=hero.x-o.x
		var dist=absf(dx)
		if o.type in [10,11] and dist<44 and hero.jump<85:
			if o.type==10:
				hero.life=mini(hero.hp,hero.life+4)
				tell("Botiquín  ·  +4 resistencia")
			else:
				ammo=10
				tell("Batería completa")
			scene.cast.erase(o)
			cue.emit("premio")
		if o.type==0 or o.type>4 or dist>630: continue
		o.dir=1 if dx>0 else -1
		o.sleep-=dt
		if o.sleep>0:
			o.walk=0
			continue
		if (o.type==3 or o.type==4) and dist<440 and (o.type==3 or o.life<=o.hp*.5):
			bolt.append({"x":o.x,"y":hero.y-54,"speed":o.dir*245,"kind":0,"ttl":2.5})
			o.sleep=1.38 if o.type==3 else .93
			o.strike=.22
		elif dist>43:
			o.x+=dt*o.speed*o.dir
			o.walk+=dt*o.speed*.091
		elif hero.jump<69 and invincible<=0:
			o.strike=.27
			o.sleep=1.25
			if o.type==2:
				grab=2.6
				index=0
			else: hurt(3 if o.type==4 else 1)
		if mode!="fight": return
	for b in bolt.duplicate():
		b.x+=dt*b.speed
		if b.kind: b.y=move_toward(b.y,b.target,absf(b.vy)*dt)
		b.ttl-=dt
		if b.ttl<=0:
			bolt.erase(b)
			continue
		if not b.kind:
			if absf(b.x-hero.x)<28 and hero.jump<60:
				bolt.erase(b)
				hurt(1)
				if mode!="fight": return
			continue
		for o in scene.cast.duplicate():
			if o.type<1 or o.type>4 or absf(b.x-o.x)>46: continue
			if b.y<o.y-T.dimensions(o).y-12 or b.y>o.y+18: continue
			bolt.erase(b)
			if b.kind==1: strike(o,2,1)
			else:
				for f in scene.cast.duplicate():
					if f.type>0 and f.type<5 and absf(f.x-o.x)<214: strike(f,5,2)
			break
	if absf(hero.x-exit.x)<54:
		if count: tell("Quedan %d  ·  %s"%[count,"retrocede" if scene.cast.any(func(p): return p.type>0 and p.type<5 and p.x<hero.x) else "avanza"])
		else:
			mode="won" if level+1<doc.levels.size() else "end"
			cue.emit("victoria")
			if mode=="end": changed.emit(0)
