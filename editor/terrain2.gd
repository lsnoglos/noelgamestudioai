extends RefCounted
## Grid guides are independent of brush footprints. Cells start at the stage origin.
const F=preload("res://editor/platforms.gd")
const LIMIT=4096

static func cell(p,dim):
	return (p/dim).floor()*dim+dim*.5

static func line(from,to,dim):
	var walk=(to-from)/dim
	var steps=maxi(1,ceili(maxf(absf(walk.x),absf(walk.y))))
	var points=[]
	for j in mini(steps+1,LIMIT+1):
		var pt=from+(walk*float(j)/steps).round()*dim
		if points.is_empty() or points.back()!=pt: points.append(pt)
	return points

static func rectangle(first,last,dim):
	var start=first.min(last)
	var n=((last-first).abs()/dim).round()+Vector2.ONE
	if n.x*n.y>LIMIT: return []
	var points=[]
	for y in int(n.y):
		for x in int(n.x): points.append(start+Vector2(x,y)*dim)
	return points

static func paint(d,index,key,layer,points,dim,fill):
	var a=d.levels[index]
	var end=Vector2(a.width,a.height)
	var blocked={}
	var occupied={}
	var solid=d.assets[key].role=="suelo"
	for o in a.objects:
		if o.layer!=layer and not (solid and o.role=="suelo"): continue
		var size=Vector2(o.w,o.h)
		var p=Vector2(o.x,o.y)
		var lo=((p-size*.5)/dim).floor().max(Vector2.ZERO)
		var hi=((p+size*.5)/dim).ceil().min((end/dim).ceil())
		if (hi.x-lo.x)*(hi.y-lo.y)>50000 or blocked.size()>100000: return "Usa un pincel mayor para esta superficie"
		for y in range(lo.y,hi.y):
			for x in range(lo.x,hi.x):
				var c=Vector2(x+.5,y+.5)*dim
				blocked[c]=true
				if c==p and dim==size and o.layer==layer and not o.locked: occupied[c]=o
	var cells=points
	if fill:
		var seed=points[0]
		var source=occupied[seed].asset if seed in occupied else ""
		if source==key: return ""
		var pending=[seed]
		var seen={}
		cells=[]
		while pending:
			var pt=pending.pop_back()
			if pt in seen or pt.x<0 or pt.y<0 or pt.x>end.x or pt.y>end.y: continue
			seen[pt]=true
			if source:
				if not pt in occupied or occupied[pt].asset!=source: continue
			elif pt in blocked: continue
			cells.append(pt)
			if cells.size()>LIMIT: return "Relleno demasiado grande. Delimita hasta 4096 mosaicos."
			for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]: pending.append(pt+offset*dim)
	for pt in cells:
		if pt.x<0 or pt.y<0 or pt.x>end.x or pt.y>end.y: continue
		if pt in blocked:
			if not pt in occupied or occupied[pt].asset==key: continue
			var old=occupied[pt]
			if not solid or old.role!="suelo":
				if not fill or old.role!=d.assets[key].role: continue
				old.asset=key
				old.label=d.assets[key].label
				continue
			old.asset=key
			old.label=d.assets[key].label
			old.terrain=key
		else:
			var made=F.add(d,index,key,pt.x,pt.y,dim.x,dim.y)
			made.layer=layer
			if solid: made.terrain=key
			blocked[pt]=true
	if d.assets.has("dirt") and d.assets.has("grass"): connect_tiles(a)
	return ""

static func connect_tiles(a):
	var map={}
	for o in a.objects:
		if o.get("terrain","") in ["grass","dirt"]: map[Vector2(o.x,o.y)]=o
	for pt in map:
		var o=map[pt]
		if o.terrain=="grass":
			o.asset="dirt" if map.has(pt-Vector2(0,o.h)) else "grass"
