extends RefCounted
## Host-authoritative arena simulation; clients render snapshots only.
const C=preload("res://runtime/capsules.gd")
const State=preload("res://runtime/combat_state.gd")
const Room=preload("res://runtime/combat_room.gd")
const V=preload("res://runtime/validate.gd")
const Library=preload("res://runtime/library.gd")
const Model=preload("res://runtime/model.gd")
const SOUNDS=["energy_pulse","energy_plasma","energy_nova"]
var actors={}
var ids=[]
var area={}
var world
var player={}
var remaining=0.0
var complete=false
var teams=true
var limit=15
var delay=5.0
var ticks=0
var shots=[]

static func fingerprint(d,folder=""):
	var areas=[]
	var hashes={}
	for a in d.levels:
		var entries=[]
		for o in a.objects:
			var asset=d.assets[o.asset]
			if not hashes.has(o.asset): hashes[o.asset]=FileAccess.get_sha256(Library.resolve(asset,folder))
			entries.append([o.asset,hashes[o.asset],asset.get("boxes",[]),o.role,o.x,o.y,o.z,o.angle,o.scale,o.hidden,o.components])
		var caps=[]
		for c in a.get("capsules",[]): caps.append([c.key,c.value,c.get("options",{})])
		areas.append([a.name,a.width,a.depth,a.river,a.river_z,a.river_width,a.road,a.road_x,a.road_width,entries,caps])
	var raw=JSON.parse_string(JSON.stringify(["noel-arena-1",areas],"",true))
	return JSON.stringify(raw,"",true).sha256_text().left(24)

func setup(game,members,local_id,host):
	world=game.world
	area=world.area
	player=game.player
	remaining=C.read(area,"arena",300)
	teams=C.option(area,"arena","teams")==1
	limit=int(C.option(area,"arena","score"))
	delay=C.option(area,"arena","respawn")
	ids=members.keys()
	ids.sort()
	# Solo NPCs and progression items are not part of a network round.
	for obj in area.objects:
		if obj.role in ["enemigo","colección","salud","salida"] and world.nodes.has(obj.id):
			var node=world.nodes[obj.id]
			world.nodes.erase(obj.id)
			world.remove_child(node)
			node.queue_free()
	var origin=game.spawn
	for i in ids.size():
		var id=ids[i]
		var obj=player.duplicate(true)
		var body=game.hero
		if id!=local_id:
			obj.id=Model.uid()
			world.spawn(game.data,obj,game.root,true)
			body=world.nodes.get(obj.id)
		if not is_instance_valid(body): continue
		var team=i%2
		var offset=Vector3((float(floori(i/2.0))-.5)*3,0,(-1 if team==0 else 1)*6)
		var start=origin+offset
		start.x=clampf(start.x,2-area.width*.5,area.width*.5-2)
		start.z=clampf(start.z,2-area.depth*.5,area.depth*.5-2)
		var state=State.new()
		state.bind(area)
		var aim=Vector2(PI if team==0 else 0,0)
		actors[id]={"body":body,"obj":obj,"name":members[id][0],"team":team,"start":start,"aim":aim,"move":Vector2.ZERO,"flags":0,"seq":-1,"last":-100,"state":state,"health":100.0,"kills":0,"deaths":0,"dead":0.0,"protect":1.0,"active":true}
		body.position=start
		body.rotation.y=aim.x
		body.set_meta("arena_peer",id)
		var art=body.get_node_or_null("Art")
		if art:
			art.visible=id!=local_id
			if teams and id!=local_id: Library.tint(art,Color("699dff") if team==0 else Color("ff7168"))
		if not host:
			body.collision_layer=0
			body.collision_mask=0

func input_frame(id,seq,move,aim,flags):
	var row=actors.get(id)
	if not row or not row.active or complete or seq<=row.seq or not Room.valid_input(seq,move,aim,flags): return
	row.seq=seq
	row.last=ticks
	row.move=move
	row.aim=aim
	row.flags=flags

func command(id,kind,value):
	var row=actors.get(id)
	if not row or not row.active or row.dead>0 or complete: return
	match kind:
		"jump":
			if row.body.is_on_floor(): row.body.velocity.y=clampf(player.components.jump,1,12)
		"reload": row.state.reload()
		"weapon": row.state.select(value)

func withdraw(id):
	if not actors.has(id): return
	var row=actors[id]
	row.active=false
	row.body.hide()
	row.body.collision_layer=0
	row.body.collision_mask=0
	var active=actors.values().filter(func(other):return other.active)
	if active.size()<2 or (teams and not active.any(func(other):return other.team==0)) or (teams and not active.any(func(other):return other.team==1)): complete=true

func reset_actor(row):
	row.body.position=row.start
	row.body.velocity=Vector3.ZERO
	row.body.collision_layer=1
	row.body.collision_mask=1
	row.body.show()
	row.state.reset()
	row.health=100
	row.protect=1.0

func score_for(team):
	var count=0
	for id in actors:
		if actors[id].team==team: count+=actors[id].kills
	return count

func hit(id,target,amount):
	var source=actors[id]
	var foe=actors[target]
	if not foe.active or foe.dead>0 or foe.protect>0 or (teams and source.team==foe.team): return
	foe.health=maxf(0,foe.health-foe.state.absorb(amount))
	if foe.health<=0:
		foe.deaths+=1
		source.kills+=1
		foe.dead=delay
		foe.body.hide()
		foe.body.collision_layer=0
		foe.body.collision_mask=0
		if (score_for(source.team) if teams else source.kills)>=limit: complete=true

func shoot(id,row):
	var amount=row.state.shoot()
	if amount<=0: return
	var origin=row.body.global_position+Vector3.UP*1.55
	var forward=-Basis.from_euler(Vector3(-row.aim.y,row.aim.x,0)).z
	var end=origin+forward*75
	var q=PhysicsRayQueryParameters3D.create(origin,end)
	q.exclude=[row.body.get_rid()]
	var result=world.get_world_3d().direct_space_state.intersect_ray(q)
	if result:
		end=result.position
		var target=result.collider.get_meta("arena_peer",0)
		if target!=id and actors.has(target): hit(id,target,amount)
	shots.append([id,origin,end,row.state.slot,not result.is_empty()])

func step(dt):
	if complete: return
	ticks+=1
	remaining=maxf(0,remaining-dt)
	if remaining<=0:
		complete=true
		return
	for id in ids:
		var row=actors.get(id)
		if not row or not row.active: continue
		if row.dead>0:
			row.dead=maxf(0,row.dead-dt)
			if row.dead<=0: reset_actor(row)
			continue
		row.protect=maxf(0,row.protect-dt)
		row.state.tick(dt)
		var body=row.body
		var move=row.move if ticks-row.last<=30 else Vector2.ZERO
		var flags=row.flags if ticks-row.last<=30 else 0
		var speed=clampf(player.components.run if (flags&2)!=0 else player.components.speed,1,20)*C.read(area,"motion",1)
		var velocity=Vector3(move.x,0,move.y).rotated(Vector3.UP,row.aim.x)*speed
		body.velocity.x=velocity.x
		body.velocity.z=velocity.z
		body.velocity.y-=19*dt
		body.move_and_slide()
		body.position.x=clampf(body.position.x,1-area.width*.5,area.width*.5-1)
		body.position.z=clampf(body.position.z,1-area.depth*.5,area.depth*.5-1)
		body.rotation.y=row.aim.x
		if body.position.y< -8: reset_actor(row)
		Library.animate(body,row.obj,"jump" if not body.is_on_floor() else ("run" if velocity.length()>.1 and (flags&2)!=0 else ("walk" if velocity.length()>.1 else "idle")))
		if (flags&1)!=0: shoot(id,row)
		if complete: break

func snapshot():
	var rows=[]
	for id in ids:
		if not actors.has(id): continue
		var r=actors[id]
		var s=r.state
		rows.append([id,r.body.position,r.aim,r.health,s.shield,s.slot,s.mags.duplicate(),s.reserves.duplicate(),s.reload_left,r.kills,r.deaths,r.dead,r.active])
	return [remaining,complete,rows]

func valid_snapshot(body):
	if not body is Array or body.size()!=3 or not V.finite(body[0],0,3600) or not body[1] is bool or not body[2] is Array or body[2].size()!=actors.size(): return false
	var seen={}
	for r in body[2]:
		if not r is Array or r.size()!=13 or not r[0] is int or not actors.has(r[0]) or r[0] in seen: return false
		seen[r[0]]=true
		if not r[1] is Vector3 or not r[1].is_finite() or absf(r[1].x)>area.width*.5+1 or absf(r[1].z)>area.depth*.5+1 or absf(r[1].y)>1000: return false
		if not r[2] is Vector2 or not r[2].is_finite() or absf(r[2].x)>PI+.01 or absf(r[2].y)>1.42: return false
		if not V.finite(r[3],0,100) or not V.finite(r[4],0,250) or not r[5] is int or r[5] not in [0,1,2]: return false
		for index in [6,7]:
			if not r[index] is Array or r[index].size()!=3: return false
			for n in r[index]:
				if not n is int or n<0 or n>240: return false
		if not V.finite(r[8],0,5) or not r[9] is int or r[9]<0 or not r[10] is int or r[10]<0 or not V.finite(r[11],0,15) or not r[12] is bool: return false
	return true

func apply_snapshot(body):
	if not valid_snapshot(body): return false
	remaining=body[0]
	complete=body[1]
	for r in body[2]:
		var row=actors[r[0]]
		var moving=row.body.position.distance_to(r[1])>.025
		row.body.position=r[1]
		Library.animate(row.body,row.obj,"walk" if moving else "idle")
		row.aim=r[2]
		row.body.rotation.y=r[2].x
		row.health=r[3]
		if r[4]<row.state.shield: row.state.shield_flash=1
		row.state.shield=r[4]
		row.state.slot=r[5]
		row.state.mags=r[6].duplicate()
		row.state.reserves=r[7].duplicate()
		row.state.reload_left=r[8]
		row.kills=r[9]
		row.deaths=r[10]
		row.dead=r[11]
		row.active=r[12]
		row.body.visible=row.active and row.dead<=0
	return true
