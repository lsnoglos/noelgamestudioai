extends RefCounted
## Stateful components shared by every area using the driving controller.
const C=preload("res://runtime/capsules.gd")
const V=preload("res://runtime/validate.gd")
const NAMES=["Restaurante Noel","La Estación","Mirador del Sol","El Buen Viaje","Café Horizonte","Las Palmeras"]
const ITEMS=["Agua","Bebida energética","Sándwich","Hamburguesa","Pizza","Almuerzo completo"]
const IDS=["water","drink","sandwich","burger","pizza","lunch"]
const PACK=["boost","energy","shop","sequence","stops","walkers","dust"]
const HALF_BAY=13.0
const TAPER=32.0
var enabled={}
var boost_left=0.0
var boost_count=0
var boost_charge=0.0
var duration=0.0
var extra=0.0
var energy=100.0
var range_m=0.0
var menu=[]
var stops=[]
var active=-1
var departed=-1
var dwell=0.0
var next_actor=0.0
var cross_rate=0.0
var side=6.5

static func layout(a):
	var result=[]
	var count=int(C.read(a,"stops",0))
	if count==0: return result
	var length=a.course.length
	# Each stop has its own approach and departure. Never tile them with scenery.
	var needed=ceili(100.0/C.read(a,"energy",90))-1
	var n=clampi(maxi(count,needed),1,maxi(1,floori(length/100.0)-1))
	for i in n:
		var slot=(int(a.course.seed)+i)%NAMES.size()
		result.append({"at":length*(i+1)/(n+1.0),"name":NAMES[slot],"index":i,"style":slot})
	return result

func bind(a):
	enabled.clear()
	for k in PACK:
		var v=C.read(a,k)
		if v!=null: enabled[k]=v
	side=a.road_width*.5
	range_m=a.course.length*enabled.get("energy",0)/100.0
	stops=layout(a)
	duration=C.option(a,"boost","duration")
	extra=C.option(a,"boost","extra")/3.6
	cross_rate=C.option(a,"walkers","crossing")*.01
	menu.clear()
	if enabled.has("shop"):
		for i in IDS.size():
			var key=IDS[i]
			menu.append({"name":ITEMS[i],"price":roundi(C.option(a,"shop",key)*enabled.shop),"gain":C.option(a,"shop",key+"_gain")})
	reset()

func reset():
	energy=100.0
	boost_count=3 if "boost" in enabled else 0
	boost_charge=1.0 if boost_count else 0.0
	boost_left=0
	active=-1
	departed=-1
	dwell=0
	next_actor=0

func restore(cp):
	if "energy" in enabled and V.finite(cp.get("energy"),0,100): energy=cp.energy
	if "boost" in enabled and V.finite(cp.get("impulses"),0,3) and V.finite(cp.get("boost_charge"),0,1) and V.finite(cp.get("boost_left"),0,10):
		boost_count=int(cp.impulses)
		boost_charge=1.0 if boost_count else cp.boost_charge
		boost_left=minf(duration,cp.boost_left)
	if V.finite(cp.get("departed"),-1,stops.size()-1): departed=int(cp.departed)
	if V.finite(cp.get("active"),0,stops.size()-1): active=int(cp.active)

func snapshot():
	return {"energy":energy,"impulses":boost_count,"boost_charge":boost_charge,"boost_left":boost_left,"departed":departed,"active":active}

func boost():
	if boost_count<1 or boost_left>0 or active>=0: return false
	boost_left=duration
	boost_count-=1
	if not boost_count: boost_charge=0
	return true

func recharge(level):
	return enabled.get("boost",18)/(1+.15*level)

func tick(dt,level):
	if boost_left>0: boost_left=maxf(0,boost_left-dt)
	elif not boost_count and "boost" in enabled:
		boost_charge=minf(1,boost_charge+dt/recharge(level))
		if boost_charge>=1:
			boost_count=3
			return true
	return false

func consume(metres):
	if range_m>0: energy=maxf(0,energy-metres*100/range_m)
	return energy<=.000001

func nearest(at):
	if not stops: return -1
	return clampi(roundi(at/stops[0].at)-1,0,stops.size()-1)

func gap(at):
	var i=nearest(at)
	return absf(stops[i].at-at) if i>=0 else INF

func extension(at):
	return 5.25*(1.0-smoothstep(HALF_BAY,HALF_BAY+TAPER,gap(at)))

func reserved(x,at,margin=0.0):
	return x>side-.5 and gap(at)<HALF_BAY+TAPER+margin

func limit(at):
	return side-1.25+extension(at)

func parking(dt,at,x,speed,grounded,braking):
	var i=nearest(at)
	if i<0 or i==departed or not braking or not grounded or speed>.01 or gap(at)>HALF_BAY-2.4 or x<side+1.25 or x>side+4.05:
		dwell=0
		return false
	dwell+=dt
	if dwell<.22: return false
	active=i
	dwell=0
	return true

func purchase(wallet,index):
	if active<0 or index<0 or index>=menu.size() or energy>=100: return false
	var item=menu[index]
	if wallet.money<item.price: return false
	wallet.money-=item.price
	energy=minf(100,energy+item.gain)
	return true

func leave():
	departed=active
	active=-1
