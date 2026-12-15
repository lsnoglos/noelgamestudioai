extends RefCounted
## Reusable arcade combat state. No scene, network, input or rendering dependencies.
const C=preload("res://runtime/capsules.gd")
const NAMES=["Pulso","Plasma","Nova"]
const COLORS=["#56eaff","#b891ff","#ffbb59"]
const FACTORS=[1.0,.7,1.8]
const TEMPO=[1.0,.6,2.0]
var first_person=false
var armed=false
var effects=0.0
var capacity=0
var shield=0.0
var shield_max=0.0
var shield_delay=0.0
var shield_rate=0.0
var since_hit=0.0
var shield_flash=0.0
var slot=0
var mags=[]
var reserves=[]
var reload_left=0.0
var reload_time=1.4
var interval=.18
var power=24.0
var cooldown=0.0
var recoil=0.0

func bind(a):
	first_person=C.find(a,"fps")>=0
	armed=C.find(a,"arsenal")>=0
	effects=C.read(a,"pulse_fx",0)
	shield_max=C.read(a,"shield",0)
	shield_delay=C.option(a,"shield","delay")
	shield_rate=C.option(a,"shield","rate")
	capacity=int(C.read(a,"arsenal",24))
	reload_time=C.option(a,"arsenal","reload")
	interval=C.option(a,"arsenal","interval")
	power=C.option(a,"arsenal","power")
	reset()

func reset():
	shield=shield_max
	since_hit=0
	shield_flash=0
	slot=0
	mags=[capacity,capacity,capacity]
	reserves=[capacity*4,capacity*4,capacity*4]
	reload_left=0
	cooldown=0
	recoil=0

func absorb(amount):
	since_hit=0
	var absorbed=minf(shield,maxf(0,amount))
	shield-=absorbed
	if absorbed>0: shield_flash=1
	return maxf(0,amount-absorbed)

func tick(dt):
	since_hit+=dt
	shield_flash=maxf(0,shield_flash-dt*3.5)
	if since_hit>=shield_delay:
		shield=minf(shield_max,shield+shield_rate*dt)
	cooldown=maxf(0,cooldown-dt)
	recoil=maxf(0,recoil-dt*6)
	if reload_left>0:
		reload_left=maxf(0,reload_left-dt)
		if reload_left<=0:
			var amount=mini(capacity-mags[slot],reserves[slot])
			mags[slot]+=amount
			reserves[slot]-=amount

func reload():
	if not armed or reload_left>0 or mags[slot]>=capacity or reserves[slot]<=0: return false
	reload_left=reload_time
	return true

func select(next):
	if not armed or next<0 or next>=NAMES.size(): return false
	slot=next
	reload_left=0
	return true

func shoot():
	if not armed or cooldown>0 or reload_left>0: return 0.0
	if mags[slot]<=0:
		reload()
		return 0.0
	mags[slot]-=1
	cooldown=interval*TEMPO[slot]
	recoil=1
	return power*FACTORS[slot]

func color():
	return Color(COLORS[slot])
