extends RefCounted
## Authoritative route in absolute metres. Traffic moves once per tick. Each
## driver retains its own collision, reward and purchase records.
const D=preload("res://runtime/drive.gd")
const PLAYING=0
const ARRIVED=1
const OUT=2
const LEFT=3
const CLOCK=3.0
var doc
var drivers={}
var grid=[]
var pool=D.new()
var elapsed=-CLOCK
var tick=0
var complete=false
var area_index=0

static func signature(d):
	var rules=d.racing.duplicate(true)
	rules.erase("save_id")
	var entries=["noel-drive-1",rules,d.rules]
	for a in d.levels:
		var vehicle=D.player(a)
		var options=[]
		for item in a.get("capsules",[]): options.append([item.key,item.value,item.get("options",{})])
		entries.append([a.name,a.course,a.road_width,vehicle.asset,vehicle.components,vehicle.paint,options])
	return entries

static func fingerprint(d):
	# NLS and game.noel decode numbers as floats, whereas a fresh scene can
	# contain integers. Compare the same JSON representation on all platforms.
	var canonical=JSON.parse_string(JSON.stringify(signature(d),"",true))
	return JSON.stringify(canonical,"",true).sha256_text().left(24)

func setup(data):
	doc=data

func lobby(members,index):
	area_index=index
	for id in drivers.keys():
		if not members.has(id): drivers.erase(id)
	for id in members:
		if not drivers.has(id):
			var car=D.new()
			car.setup(doc,"")
			car.wallet.money=120
			drivers[id]={"drive":car,"name":members[id][0]}
		drivers[id].drive.bind_area(doc.levels[index])

func start(members,index,epoch):
	lobby(members,index)
	grid=members.keys()
	grid.sort()
	var a=doc.levels[index]
	var seed_value=int(a.course.seed)+epoch*157
	pool=D.new()
	pool.setup(doc,"")
	pool.start(a,index,seed_value,false)
	tick=0
	elapsed=-CLOCK
	complete=false
	for slot in grid.size():
		var row=drivers[grid[slot]]
		var d=row.drive
		d.wallet.round=1
		d.start(a,index,seed_value,false)
		d.lane=(slot-(grid.size()-1)*.5)*3
		row.merge({"status":PLAYING,"time":0.0,"sequence":-1,"turn":0.0,"flags":0,"last":-200,"contacts":{},"entered":-1.0,"resume":-1.0},true)

func withdraw(id):
	var row=drivers.get(id)
	if row and row.get("status")==PLAYING:
		row.status=LEFT
		row.drive.speed=0
		row.drive.finished=true

func input_frame(id,sequence,turn,flags):
	var row=drivers.get(id)
	if not row or row.status!=PLAYING or sequence<=row.sequence or not D.V.finite(turn,-1,1) or not flags is int or flags<0 or flags>3: return
	row.sequence=sequence
	row.turn=turn
	row.flags=flags
	row.last=tick

func command(id,kind,value):
	var row=drivers.get(id)
	if not row or row.status!=PLAYING or elapsed<0 or row.resume>=0: return false
	var d=row.drive
	match kind:
		"jump": return d.jump()
		"boost": return d.boost()
		"meal":
			if d.service.active<0 or row.entered<0 or elapsed-row.entered<d.service.enabled.sequence-.05: return false
			if value!=-1 and not d.purchase(value): return false
			row.resume=elapsed+.46
			return true
	return false

func step(dt):
	if complete: return
	tick+=1
	elapsed+=dt
	if elapsed<0: return
	var racing=[]
	for id in grid:
		var row=drivers[id]
		var d=row.drive
		if row.status!=PLAYING: continue
		if row.resume>=0 and elapsed>=row.resume:
			d.leave_stop()
			row.resume=-1.0
			row.entered=-1.0
			row.flags=0
			row.turn=0
		if d.service.active>=0: continue
		if tick-row.last>30:
			row.turn=0
			row.flags=2
		d.advance(dt,row.turn,(row.flags&1)!=0,(row.flags&2)!=0,true)
		if d.service.active>=0:
			row.entered=elapsed
		elif not d.finished:
			racing.append(row)
	spawn_near(racing,dt)
	advance_actors(racing,dt)
	complete=true
	for id in grid:
		var row=drivers[id]
		if row.status!=PLAYING: continue
		var d=row.drive
		if not d.finished: d.finish_line()
		if d.finished:
			row.time=elapsed
			row.status=ARRIVED if "victoria" in d.events else OUT
		else: complete=false

func spawn_near(rows,dt):
	for row in rows:
		var d=row.drive
		d.cooldown-=dt
		if d.cooldown<=0 and d.speed>1:
			pool.speed=d.speed
			pool.distance=d.distance
			pool.elapsed=elapsed
			var old=pool.actors.size()
			pool.spawn()
			d.cooldown=pool.cooldown
			var at=d.distance+pool.actors.back().z
			# Never create an obstacle immediately in front of another group.
			if pool.actors.slice(0,old).any(func(o):return absf(o.z-at)<50) or rows.any(func(r):return r!=row and r.drive.distance>d.distance+12 and absf(r.drive.distance-at)<maxf(54,r.drive.speed*1.55)):
				pool.actors.resize(old)
			else:
				for j in range(old,pool.actors.size()): pool.actors[j].z+=d.distance
		if "walkers" in d.service.enabled and d.distance>=d.service.next_actor:
			d.service.next_actor=d.distance+pool.street_rng.randf_range(30,49)
			var at=d.distance+175
			if at>=d.course.length or d.service.gap(at)<=72 or pool.civilians.any(func(o):return absf(o.z-at)<26): continue
			pool.add_civil((d.service.side+1.18)*(-1 if pool.street_rng.randf()<.5 else 1),at,pool.street_rng.randf()<d.service.cross_rate)

func advance_actors(rows,dt):
	for o in pool.actors+pool.civilians:
		var before=o.z
		var civil=o.kind=="civil"
		if civil:
			if o.pending:
				var eta=INF
				for row in rows:
					var d=row.drive
					if o.z>d.distance and d.speed>5: eta=minf(eta,(o.z-d.distance)/d.speed)
				if eta<2.7:
					o.pending=false
					if eta>2.2:
						o.cross=-signf(o.x)
						for row in rows:
							if absf(row.drive.distance-o.z)<185: row.drive.events.append("cruce")
			D.gait(o,dt,pool.service.side)
		else:
			o.z-=o.speed*dt
			if o.kind=="dog": o.x+=3.8*dt
		var keep=false
		for row in rows:
			var d=row.drive
			var gap=o.z-d.distance
			if gap < -17 or gap>218: continue
			keep=true
			if d.finished: continue
			var prev=before-d.distance+d.speed*dt
			if gap>5 or prev< -5: continue
			if not row.contacts.has(o.id): row.contacts[o.id]=o.duplicate()
			var local=row.contacts[o.id]
			if local.get("hit",false): continue
			local.x=o.x
			local.z=gap
			if civil:
				if gap<=2.34 and prev>=-2.34 and absf(d.lane-o.x)<1.25 and d.jump_y<1.7 and d.speed>.1:
					d.impact(local)
					local.hit=true
			elif d.encounter(local,prev): local.hit=true
		if not keep or (civil and pool.service.gap(o.z)<46) or (o.kind=="dog" and o.x>8):
			if civil: pool.civilians.erase(o)
			else: pool.actors.erase(o)
			for row in drivers.values(): row.contacts.erase(o.id)
