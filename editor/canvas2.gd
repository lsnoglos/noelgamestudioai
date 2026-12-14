extends Control
const M=preload("res://runtime/model.gd")
const Factory=preload("res://editor/platforms.gd")
const UI=preload("res://editor/ui.gd")
var art=preload("res://runtime/sprites.gd").new()
var studio
var focus=Vector2(594,360)
var zoom=.56
const Terrain=preload("res://editor/terrain2.gd")
var snap=false
var mode="Normal"
var tile_size=Vector2.ZERO
var manual_layer=false
var pending=""
var hovering=""
var preview_pt=Vector2.ZERO
var corner=Vector2.ZERO
var resize_data={}
var pointer_inside=false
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
	mouse_exited.connect(func():
		pointer_inside=false
		hovering=""
		queue_redraw())
	resized.connect(auto_fit)
	refresh()

func auto_fit():
	if fit and size.y>30 and size.x>30:
		var a=studio.area()
		zoom=minf((size.x-24)/a.width,(size.y-30)/a.height)
		focus=Vector2(a.width,a.height)*.5
	queue_redraw()

func fit_all():
	fit=true
	auto_fit()

func set_tool(t):
	tool=t
	if studio.tools_bar:
		for b in studio.tools_bar.get_children():
			if b.text==t: b.button_pressed=true
	pending=""
	hovering=""
	stroke.clear()
	painting=false
	drag=false
	queue_redraw()

func dim():
	var e=studio.db.data.assets[brush]
	return Vector2(tile_size.x if tile_size.x else e.w,tile_size.y if tile_size.y else e.h)

func target_layer(key):
	if manual_layer: return active_layer
	var slot=studio.db.data.assets[key].layer
	for i in art.layers.size():
		if art.layers[i].get("slot",Factory.NAMES.find(art.layers[i].name))==slot: return i
	return mini(slot,art.layers.size()-1)

func writable(i):
	var layer=art.layers[i]
	return layer.visible and not layer.locked

func inside(pt):
	var a=studio.area()
	return Rect2(0,0,a.width,a.height).has_point(pt)

func limit(pt,extent):
	var a=studio.area()
	var end=Vector2(a.width,a.height)
	var inset=(end.min(extent))*.5
	return pt.clamp(inset,end-inset)

func placement(key,pt):
	var e=studio.db.data.assets[key]
	return limit(quantize(pt),Vector2(e.w,e.h))

func _notification(what):
	if what==NOTIFICATION_DRAG_END:
		hovering=""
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

func _can_drop_data(p,k):
	hovering=""
	preview_pt=world(p)
	pointer_inside=inside(preview_pt)
	queue_redraw()
	if not (k is String and studio.db.data.assets.has(k) and pointer_inside and writable(target_layer(k))): return false
	hovering=k
	return true
func _drop_data(p,k):
	if not _can_drop_data(p,k): return
	set_tool("Seleccionar")
	studio.place(k,world(p))

func pick(p):
	if not inside(p): return ""
	for i in range(art.layers.size()-1,-1,-1):
		var l=art.layers[i]
		if not l.visible or l.locked or (mode=="Aislamiento" and i!=active_layer): continue
		var group=art.groups[l.id]
		for j in range(group.size()-1,-1,-1):
			var o=group[j]
			if o.hidden or o.locked: continue
			var v=(p-Vector2(o.x,o.y)).rotated(-deg_to_rad(o.angle))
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
				dup.x=limit(Vector2(o.x+a.grid,o.y),Vector2(o.w,o.h)).x
				a.objects.append(dup)
				result.append(dup.id)
			"move":
				var dest=limit(Vector2(o.x,o.y)+delta,Vector2(o.w,o.h))
				o.x=dest.x
				o.y=dest.y
				result.append(o.id)
	Terrain.connect_tiles(a)
	many=result
	studio.selected="" if not many else many.back()
	delta=Vector2.ZERO
	studio.commit(d,{"delete":"Objetos eliminados","move":"Posición actualizada","copy":"Duplicado"}[job])

func paint_at(p):
	if not inside(p): return
	if tool=="Borrar":
		var id=pick(p)
		if id and id not in stroke: stroke.append(id)
	elif brush and writable(target_layer(brush)):
		var cell=Terrain.cell(p,dim())
		if tool=="Rectángulo":
			if stroke.size()>1: stroke.pop_back()
			stroke.append(cell)
		elif stroke.is_empty(): stroke.append(cell)
		elif tool=="Pincel":
			for pt in Terrain.line(stroke.back(),cell,dim()):
				if pt not in stroke and stroke.size()<Terrain.LIMIT: stroke.append(pt)
	queue_redraw()

func finish_stroke():
	if stroke.is_empty(): return
	var points=stroke
	stroke=[]
	var d=studio.db.data.duplicate(true)
	var a=d.levels[studio.idx]
	if tool=="Borrar":
		a.objects=a.objects.filter(func(o):return o.id not in points)
		Terrain.connect_tiles(a)
	else:
		if not brush or not writable(target_layer(brush)): return
		if tool=="Rectángulo":
			points=Terrain.rectangle(points[0],points.back(),dim())
			if not points: return studio.message("Máximo 4096 celdas por trazo")
		var error=Terrain.paint(d,studio.idx,brush,art.layers[target_layer(brush)].id,points,dim(),tool=="Rellenar")
		if error: return studio.message(error)
	if a.objects!=studio.area().objects: studio.commit(d,"Trazo de mosaicos")

func handles():
	var out={}
	if many.size()!=1: return out
	var o=studio.obj()
	if not o or not allowed(o): return out
	var size_px=resize_data.get("dim",Vector2(o.w,o.h))
	var center=resize_data.get("p",Vector2(o.x,o.y))
	for c in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		out[c]=screen(center+(c*size_px*.5).rotated(deg_to_rad(o.angle)))
	return out

func resize_to(point,aspect):
	var o=studio.obj()
	var rad=deg_to_rad(o.angle)
	var extent=Vector2(o.w,o.h)
	var fixed=Vector2(o.x,o.y)-(corner*extent*.5).rotated(rad)
	var span=((point-fixed).rotated(-rad)*corner).clamp(Vector2.ONE,Vector2.ONE*8192)
	if aspect: span=extent*clampf(maxf(span.x/extent.x,span.y/extent.y),1.0/minf(o.w,o.h),8192.0/maxf(o.w,o.h))
	var center=fixed+(corner*span*.5).rotated(rad)
	resize_data={"dim":span,"p":limit(center,span)}
	queue_redraw()

func finish_resize():
	corner=Vector2.ZERO
	if not resize_data: return
	var copy=studio.db.data.duplicate(true)
	var o=M.locate(copy.levels[studio.idx],studio.selected)
	o.x=resize_data.p.x
	o.y=resize_data.p.y
	o.w=resize_data.dim.x
	o.h=resize_data.dim.y
	resize_data={}
	studio.commit(copy,"Tamaño actualizado")

func _gui_input(e):
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:
			pan=e.pressed
			pending=""
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			fit=false
			var pt=world(e.position)
			zoom=clampf(zoom*(1.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.15),.001,5)
			focus+=pt-world(e.position)
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				origin=world(e.position)
				if pending:
					if inside(origin):
						studio.place(pending,origin)
						pending=""
					return
				if tool=="Seleccionar":
					var corners=handles()
					for c in corners:
						if corners[c].distance_to(e.position)<=7:
							corner=c
							return
				if not inside(origin): return
				if tool!="Seleccionar":
					if not brush and tool!="Borrar": return studio.message("Elige un recurso de la biblioteca")
					if tool!="Borrar" and not writable(target_layer(brush)): return studio.message("Capa oculta o bloqueada")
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
				if corner!=Vector2.ZERO: finish_resize()
				if painting: finish_stroke()
				if drag and delta!=Vector2.ZERO: batch("move")
				drag=false
				painting=false
	if e is InputEventMouseMotion:
		preview_pt=world(e.position)
		pointer_inside=inside(preview_pt)
		if corner!=Vector2.ZERO: resize_to(preview_pt,e.shift_pressed)
		elif pan:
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
		if o and drag and allowed(o): preview[id]={"p":limit(Vector2(o.x,o.y)+delta,Vector2(o.w,o.h))}
		if resize_data: preview[id]=resize_data
	art.paint(self,v,0,preview,many,-v.position*zoom,zoom,{"layer":active_layer,"mode":mode})
	var unit=Vector2.ONE*a.grid*zoom
	if grid and unit.x>7:
		var color=Color(.09,.12,.2,.16)
		for x in range(ceili(maxf(0,v.position.x)/a.grid),floori(minf(a.width,v.end.x)/a.grid)+1):
			var p=screen(Vector2(x*a.grid,0))
			draw_line(p,p+Vector2(0,bounds.size.y),color)
		for y in range(ceili(maxf(0,v.position.y)/a.grid),floori(minf(a.height,v.end.y)/a.grid)+1):
			var p=screen(Vector2(0,y*a.grid))
			draw_line(p,p+Vector2(bounds.size.x,0),color)
	var key=hovering if hovering else pending
	if not key and tool in ["Rectángulo","Pincel","Rellenar"]: key=brush
	if key and pointer_inside and studio.db.data.assets.has(key):
		var e=studio.db.data.assets[key]
		var paint=not hovering and not pending
		var dims=dim() if paint else Vector2(e.w,e.h)
		var c=Terrain.cell(preview_pt,dims) if paint else placement(key,preview_pt)
		var tex=art.icon(e)
		if tex: draw_texture_rect(tex,Rect2(screen(c)-dims*zoom*.5,dims*zoom),false,Color(1,1,1,.7))
	if brush and stroke and tool!="Borrar":
		var dims=dim()*zoom
		var points=Terrain.rectangle(stroke[0],stroke.back(),dim()) if tool=="Rectángulo" else stroke
		for pt in points: draw_rect(Rect2(screen(pt)-dims*.5,dims),Color(1,.9,.3,.45))
	# Mask overscan, including rotated sprites, to the exact stage edges.
	for r in [Rect2(0,0,size.x,bounds.position.y),Rect2(0,bounds.end.y,size.x,size.y-bounds.end.y),Rect2(0,0,bounds.position.x,size.y),Rect2(bounds.end.x,0,size.x-bounds.end.x,size.y)]:
		if r.has_area(): draw_rect(r,Color("0c1320"))
	draw_rect(bounds,UI.ACCENT,false,1)
	if tool=="Seleccionar":
		for pt in handles().values():
			draw_rect(Rect2(pt-Vector2.ONE*5,Vector2.ONE*10),Color("14293c"))
			draw_rect(Rect2(pt-Vector2.ONE*3,Vector2.ONE*6),UI.ACCENT)
	draw_string(ThemeDB.fallback_font,Vector2(12,size.y-2),"%.1f%%   ·   %d × %d px   ·   %s   %s   ·   %d seleccionados"%[zoom*100,a.width,a.height,tool,key,many.size()],0,-1,12,Color.WHITE)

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
