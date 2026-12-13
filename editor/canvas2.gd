extends Control
const M=preload("res://runtime/model.gd")
const Factory=preload("res://editor/platforms.gd")
const UI=preload("res://editor/ui.gd")
var art=preload("res://runtime/sprites.gd").new()
var studio
var focus=Vector2(594,360)
var zoom=.56
var snap=true
var grid=true
var many=[]
var clipboard=[]
var brush=""
var tool="Seleccionar"
var pan=false
var drag=false
var origin=Vector2.ZERO
var delta=Vector2.ZERO
var stroke=[]
var active_layer=0
var fit=true
var painting=false

func _ready():
	clip_contents=true
	resized.connect(auto_fit)
	refresh()

func auto_fit():
	if fit and size.y>10:
		zoom=clampf(minf(size.x/studio.db.data.graphics.width,size.y/studio.db.data.graphics.height),.07,2)
		focus=Vector2(size.x/zoom*.5,studio.area().height-studio.db.data.graphics.height*.5)
	queue_redraw()

func refresh():
	var a=studio.area()
	art.prepare(studio.db.data,a,studio.db.root)
	if art.error: studio.message(art.error)
	active_layer=clampi(active_layer,0,a.layers.size()-1)
	many=many.filter(func(id): return not M.locate(a,id).is_empty())
	if studio.selected not in many: many=[studio.selected] if studio.selected else []
	queue_redraw()

func redraw(): queue_redraw()
func view(): return Rect2(focus-size/(zoom*2),size/zoom)
func world(p): return view().position+p/zoom
func screen(p): return (p-view().position)*zoom
func quantize(p):
	var a=studio.area()
	return (p.snapped(Vector2.ONE*a.grid) if snap else p).clamp(Vector2.ZERO,Vector2(a.width,a.height))

func _can_drop_data(_p,k): return k is String and studio.db.data.assets.has(k)
func _drop_data(p,k):
	tool="Seleccionar"
	studio.place(k,world(p))

func pick(p):
	for i in range(art.layers.size()-1,-1,-1):
		var l=art.layers[i]
		if not l.visible or l.locked: continue
		var group=art.groups[l.id]
		for j in range(group.size()-1,-1,-1):
			var o=group[j]
			if o.hidden or o.locked: continue
			var v=(p-art.coord(l,o,view().position,0)).rotated(-deg_to_rad(o.angle))
			if absf(v.x)<=o.w*.5 and absf(v.y)<=o.h*.5:
				active_layer=i
				return o.id
	return ""

func allowed(o):
	if o.locked or o.hidden: return false
	for l in art.layers:
		if o.layer==l.id: return not l.locked and l.visible
	return false

func batch(job):
	var d=studio.db.data.duplicate(true)
	var a=d.levels[studio.idx]
	var result=[]
	var copy_group=M.uid()
	for o in a.objects.duplicate():
		if o.id not in many or not allowed(o): continue
		match job:
			"delete": a.objects.erase(o)
			"copy":
				var dup=o.duplicate(true)
				dup.id=M.uid()
				if dup.get("group",""): dup.group=copy_group
				dup.x=mini(a.width,o.x+a.grid)
				a.objects.append(dup)
				result.append(dup.id)
			"move":
				o.x=clampf(o.x+delta.x,0,a.width)
				o.y=clampf(o.y+delta.y,0,a.height)
				result.append(o.id)
	many=result
	studio.selected="" if not many else many.back()
	delta=Vector2.ZERO
	studio.commit(d,{"delete":"Objetos eliminados","move":"Posición actualizada","copy":"Duplicado"}[job])

func paint_at(p):
	if not brush and tool!="Borrar": return
	var cell=quantize(p)
	if tool=="Borrar":
		var id=pick(p)
		if id and id not in stroke: stroke.append(id)
	elif cell not in stroke and stroke.size()<1000: stroke.append(cell)
	queue_redraw()

func finish_stroke():
	if stroke.is_empty(): return
	var d=studio.db.data.duplicate(true)
	var a=d.levels[studio.idx]
	if tool=="Borrar":
		a.objects=a.objects.filter(func(o):return o.id not in stroke)
	else:
		if tool=="Rectángulo":
			var start=stroke[0].min(stroke.back())
			var end=stroke[0].max(stroke.back())
			stroke=[]
			for y in range(start.y,end.y+1,a.grid):
				for x in range(start.x,end.x+1,a.grid):
					stroke.append(Vector2(x,y))
					if stroke.size()>1000:
						stroke.clear()
						return studio.message("Máximo 1000 celdas por trazo")
		for pt in stroke: Factory.add(d,studio.idx,brush,pt.x,pt.y)
	stroke=[]
	studio.commit(d,"Trazo de mosaicos")

func _gui_input(e):
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]: pan=e.pressed
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			fit=false
			var pt=world(e.position)
			zoom=clampf(zoom*(1.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.15),.05,5)
			focus+=pt-world(e.position)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				origin=world(e.position)
				if tool!="Seleccionar":
					painting=true
					paint_at(origin)
				else:
					var id=pick(origin)
					if not e.shift_pressed and id not in many: many.clear()
					if id:
						if id in many and e.shift_pressed: many.erase(id)
						elif id not in many: many.append(id)
					var chosen=M.locate(studio.area(),id)
					if chosen and chosen.get("group","") and id in many:
						for other in studio.area().objects:
							if other.get("group","")==chosen.group and other.id not in many and allowed(other): many.append(other.id)
					drag=not many.is_empty()
					studio.select(many.back() if many else "")
			else:
				if painting: finish_stroke()
				if drag and delta!=Vector2.ZERO: batch("move")
				drag=false
				painting=false
	if e is InputEventMouseMotion:
		if pan:
			fit=false
			focus-=e.relative/zoom
		elif painting: paint_at(world(e.position))
		elif drag:
			delta=world(e.position)-origin
			if snap: delta=delta.snapped(Vector2.ONE*studio.area().grid)
	queue_redraw()

func _draw():
	var a=studio.area()
	var v=view()
	var bounds=Rect2(screen(Vector2.ZERO),Vector2(a.width,a.height)*zoom)
	draw_rect(Rect2(Vector2.ZERO,size),Color("0c1320"))
	draw_rect(bounds,Color(a.ground))
	var preview={}
	for id in many:
		var o=M.locate(a,id)
		if o and drag: preview[id]={"p":Vector2(o.x,o.y)+delta}
	art.paint(self,v,0,preview,many,-v.position*zoom,zoom)
	var unit=Vector2.ONE*a.grid*zoom
	if grid and unit.x>7:
		var color=Color(.09,.12,.2,.16)
		for x in range(ceili(maxf(0,v.position.x)/a.grid),floori(minf(a.width,v.end.x)/a.grid)+1):
			var p=screen(Vector2(x*a.grid,0))
			draw_line(p,p+Vector2(0,bounds.size.y),color)
		for y in range(ceili(maxf(0,v.position.y)/a.grid),floori(minf(a.height,v.end.y)/a.grid)+1):
			var p=screen(Vector2(0,y*a.grid))
			draw_line(p,p+Vector2(bounds.size.x,0),color)
	for pt in stroke:
		if pt is Vector2: draw_rect(Rect2(screen(pt)-unit*.5,unit),Color(1,.9,.3,.45))
	draw_rect(bounds,UI.ACCENT,false,1)
	draw_string(ThemeDB.fallback_font,Vector2(12,size.y-11),"%d%%   ·   %s    %s   ·   %d seleccionados"%[zoom*100,tool,brush if tool!="Seleccionar" else "",many.size()],0,-1,13,Color.WHITE)

func group_selection(together):
	if many.size()<2: return
	var group=M.uid() if together else ""
	var copy=studio.db.data.duplicate(true)
	for o in copy.levels[studio.idx].objects:
		if o.id in many and allowed(o): o.group=group
	studio.commit(copy,"Grupo creado" if together else "Grupo separado")

func copy_objects():
	clipboard=[]
	for o in studio.area().objects:
		if o.id in many: clipboard.append(o.duplicate(true))
	studio.message("%d objetos copiados"%clipboard.size())

func paste_objects():
	if not clipboard: return
	var copy=studio.db.data.duplicate(true)
	var a=copy.levels[studio.idx]
	var group=M.uid()
	var shift=quantize(focus)-Vector2(clipboard[0].x,clipboard[0].y)
	var result=[]
	for original in clipboard:
		if not copy.assets.has(original.asset): return studio.message("Falta el recurso de la copia")
		var pasted=Factory.add(copy,studio.idx,original.asset,0,0)
		var layer=pasted.layer
		pasted.merge(original,true)
		if not a.layers.any(func(l):return l.id==original.layer): pasted.layer=layer
		pasted.id=M.uid()
		pasted.x+=shift.x
		pasted.y+=shift.y
		if original.get("group",""): pasted.group=group
		result.append(pasted.id)
	if M.check(copy): return studio.message("La copia no cabe en la posición actual")
	many=result
	studio.selected=many.back()
	studio.commit(copy,"Objetos pegados")
