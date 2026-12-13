extends RefCounted
const Model=preload("res://runtime/model.gd")

static func put(d,a,key,x,z,scale=1.0,angle=0.0):
	var o=Model.instance(key,d.assets[key],x,z)
	o.scale=scale
	o.angle=angle
	a.objects.append(o)
	return o

static func build():
	var d=Model.create("Bosque abandonado")
	d.story="El río se llevó las voces del valle. Sus guardianes custodian los sellos del sol."
	d.goal="Recoge los sellos y cruza el portal"
	d.levels=[Model.level("El vado"),Model.level("La arboleda")]
	var rng=RandomNumberGenerator.new()
	rng.seed=1979
	for index in 2:
		var a=d.levels[index]
		a.road=true
		a.river=index==0
		put(d,a,"rogue_hooded",0,18)
		if a.river: put(d,a,"puente",0,0)
		put(d,a,"cabana",-7,-13)
		put(d,a,"sello",0,11)
		if index==0: put(d,a,"sello",-7,-13)
		put(d,a,"cura",3,5)
		put(d,a,"skeleton_minion",2,6)
		put(d,a,"skeleton_warrior",-2,-6)
		if index: put(d,a,"skeleton_rogue",2,-13)
		var portal=put(d,a,"arco",0,-20)
		portal.components.required=2-index
		for j in 480:
			var x=rng.randf_range(-95,95)
			var z=rng.randf_range(-95,95)
			if abs(x)<4.7 or (abs(z)<5 and a.river) or (abs(z+13)<6 and abs(x+7)<6): continue
			var list=["cedro","roble","ceiba","ambar","mata","roca"]
			put(d,a,list[rng.randi_range(0,list.size()-1)],snappedf(x,0.1),snappedf(z,0.1),snappedf(rng.randf_range(.65,1.45),.01),rng.randi_range(0,360))
		for z in [-22,-16,-10,-6,6,10,16,22]:
			for s in [-1,1]:
				if s<0 and z in [-16,-10]: continue
				put(d,a,"ambar" if z in [-6,16] else "cedro",s*rng.randf_range(5.3,7.8),z)
	return d
