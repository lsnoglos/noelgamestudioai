extends RefCounted
## One bounded view per recipient. Public rows use the same grid until the
## next start. Only the recipient gets the wallet, battery and charge state.
const Field=preload("res://runtime/race_field.gd")
const V=preload("res://runtime/validate.gd")
const KINDS=["car","dog","cone"]
const STEP=4
const STRIDE=14
const CAR=6
const PERSON=6
const CARS_LIMIT=12
const PEOPLE_LIMIT=12

static func encode(field,id):
	var me=field.drivers[id].drive
	var cars=PackedFloat32Array()
	for key in field.grid:
		var row=field.drivers[key]
		var d=row.drive
		var p=d.wallet.parts
		cars.append_array(PackedFloat32Array([d.distance,d.lane,d.speed,d.turn,d.jump_y,d.vertical,d.service.boost_left,d.service.active,row.status,row.time,p[6],p[7],p[8],p[9]]))
	var j=me.service
	var personal=PackedFloat32Array([me.lives,me.immune,me.jumps,me.charge,j.energy,j.boost_count,j.boost_charge,j.departed,me.elapsed,me.fine_paid])
	var cars_near=PackedFloat32Array()
	var people=PackedFloat32Array()
	for o in field.pool.actors:
		if o.z-me.distance< -14 or o.z-me.distance>190: continue
		cars_near.append_array(PackedFloat32Array([o.id,o.x,o.z,KINDS.find(o.kind),maxi(0,me.config.traffic.find(o.asset)),int(o.heart)]))
		if cars_near.size()==CAR*CARS_LIMIT: break
	for o in field.pool.civilians:
		if o.z-me.distance< -14 or o.z-me.distance>145: continue
		people.append_array(PackedFloat32Array([o.id,o.x,o.z,o.walk,o.direction,o.cross]))
		if people.size()==PERSON*PEOPLE_LIMIT: break
	return [field.elapsed,field.complete,cars,personal,int(me.wallet.money),cars_near,people]

static func vector(a,stride,limit):
	if not a is PackedFloat32Array or a.size()%stride!=0 or a.size()>stride*limit: return false
	for v in a:
		if not is_finite(v) or absf(v)>16777216: return false
	return true

static func valid(b,count,d):
	if not b is Array or b.size()!=7 or not V.finite(b[0],-4,86400) or not b[1] is bool or not b[4] is int or b[4]<0 or b[4]>1e10: return false
	if not vector(b[2],STRIDE,count) or b[2].size()!=STRIDE*count or not vector(b[3],10,1) or b[3].size()!=10: return false
	if not vector(b[5],CAR,CARS_LIMIT) or not vector(b[6],PERSON,PEOPLE_LIMIT): return false
	var a=b[2]
	for i in range(0,a.size(),STRIDE):
		if a[i]<0 or a[i]>d.course.length+.01 or absf(a[i+1])>d.service.side+6 or a[i+2]<0 or a[i+2]>160 or absf(a[i+3])>1 or a[i+4]<0 or a[i+4]>6 or absf(a[i+5])>18 or a[i+6]<0 or a[i+6]>10: return false
		if a[i+7]< -1 or a[i+7]>=d.service.stops.size() or a[i+7]!=floor(a[i+7]) or a[i+8] not in [0.0,1.0,2.0,3.0]: return false
		for k in 4:
			var value=a[i+10+k]
			if value<0 or value>Field.D.CAPS[6+k] or value!=floor(value): return false
	var p=b[3]
	if p[0]<0 or p[0]>100000 or p[1]<0 or p[2]<0 or p[2]>3 or p[3]<0 or p[3]>1 or p[4]<0 or p[4]>100 or p[5]<0 or p[5]>3 or p[6]<0 or p[6]>1 or p[7]< -1 or p[7]>=d.service.stops.size(): return false
	for i in range(0,b[5].size(),CAR):
		var v=b[5]
		if v[i]<1 or absf(v[i+1])>50 or absf(v[i+2])>51000 or v[i+3] not in [0.0,1.0,2.0] or v[i+4]<0 or v[i+4]>=d.config.traffic.size() or v[i+4]!=floor(v[i+4]) or v[i+5] not in [0.0,1.0]: return false
	for i in range(0,b[6].size(),PERSON):
		var v=b[6]
		if v[i]<1 or absf(v[i+1])>50 or absf(v[i+2])>51000 or absf(v[i+4])!=1 or absf(v[i+5])>1: return false
	return true

static func apply_stats(b,d):
	var p=b[3]
	d.lives=int(p[0])
	d.immune=p[1]
	d.jumps=int(p[2])
	d.charge=p[3]
	d.service.energy=p[4]
	d.service.boost_count=int(p[5])
	d.service.boost_charge=p[6]
	d.service.departed=int(p[7])
	d.elapsed=p[8]
	d.fine_paid=int(p[9])
	d.wallet.money=b[4]

static func scenery(b,d):
	d.actors.clear()
	d.civilians.clear()
	var v=b[5]
	for i in range(0,v.size(),CAR):
		var kind=KINDS[int(v[i+3])]
		var asset=d.config.traffic[int(v[i+4])] if kind=="car" else (d.config.dog if kind=="dog" else d.config.obstacle)
		d.actors.append({"id":int(v[i]),"x":v[i+1],"z":v[i+2]-d.distance,"kind":kind,"asset":asset,"heart":v[i+5]>0})
	v=b[6]
	for i in range(0,v.size(),PERSON):
		d.civilians.append({"kind":"civil","id":int(v[i]),"x":v[i+1],"z":v[i+2]-d.distance,"walk":v[i+3],"direction":v[i+4],"cross":v[i+5]})

static func standings(cars,names):
	var result=[]
	for i in names.size():
		var offset=i*STRIDE
		result.append({"slot":i,"name":names[i],"distance":cars[offset],"status":int(cars[offset+8]),"time":cars[offset+9],"stop":cars[offset+7]>=0})
	result.sort_custom(func(a,b):
		var order=[1,0,2,3]
		if a.status!=b.status: return order[a.status]<order[b.status]
		if a.status==Field.ARRIVED and a.time!=b.time: return a.time<b.time
		if a.distance!=b.distance: return a.distance>b.distance
		return a.slot<b.slot)
	return result
