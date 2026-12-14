extends SceneTree
## Fixed-step driving using steering, braking and a meal. The test buys parts with its own earnings.
const F=preload("res://editor/racing.gd")
const Drive=preload("res://runtime/drive.gd")
var pairs=0
var passed=0
var hits=0
var meals=0
var wins=0
var best=0
var spent=0
var target=0.0
var lead=-1

func steering(d):
	var front=[]
	for o in d.actors:
		if o.passed: continue
		if front.is_empty() or absf(o.z-front[0].z)<.001: front.append(o)
	if front and lead!=front[0].id:
		var a=front[0]
		lead=a.id
		if front.size()==2:
			pairs+=1
			target=signf(d.lane)*1.04
		elif a.kind=="dog":
			target=-4.3
		else:
			target=a.x+2.55*(1 if a.x<d.lane else -1)
			if absf(target)>5: target=a.x-2.55*signf(target)
	return clampf((target-d.lane)*4,-1,1)

func _init():
	var doc=F.create()
	var d=Drive.new()
	d.setup(doc,"")
	var frames=0
	var completed=[0,0,0,0]
	while frames<7200*60:
		var i=int(d.wallet.runs)%4
		d.start(doc.levels[i],i)
		target=0.0
		while not d.finished and d.elapsed<240:
			if d.service.active>=0:
				for item in range(5,-1,-1):
					if d.purchase(item):
						meals+=1
						break
				d.leave_stop()
			var turn=steering(d)
			var brake=false
			for place in d.service.stops:
				var gap=place.at-d.distance
				if place.index!=d.service.departed and d.service.energy<55 and d.wallet.money>=25 and gap>=-7 and gap<115:
					turn=1
					brake=gap<=d.brake_distance()+.4
			d.advance(1.0/60,turn,true,brake)
			frames+=1
			best=maxi(best,d.level())
			for e in d.events:
				if e=="premio": passed+=1
				if e=="impacto": hits+=1
				if e=="victoria":
					wins+=1
					completed[i]+=1
			d.events.clear()
		if not d.finished: break
		for k in [0,3,1,4,5,2,8,7,6,9]:
			var cost=d.price(k)
			if d.buy(k): spent+=cost
	print("Comidas ",meals)
	var ok=meals>0 and frames>=7200*60 and completed.min()>=5 and wins==d.wallet.round-1 and best==35 and pairs>0 and spent>0 and passed>0 and d.wallet.money>=0
	print("PASS " if ok else "FAIL ","Simulación · %.1f s · %.1f km · %d intentos · victorias %s · nivel %d · %d parejas · %d premios · %d impactos · $%d invertidos · mejoras %s"%[frames/60.0,d.wallet.metres/1000.0,d.wallet.runs,completed,best,pairs,passed,hits,spent,d.wallet.parts])
	quit(0 if ok else 1)
