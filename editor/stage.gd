extends Control
## Map coordinates and camera picking both use X/Z in metres. Drag previews never touch the document.
const World=preload("res://runtime/world.gd")
const Model=preload("res://runtime/model.gd")
const UI=preload("res://editor/ui.gd")
var studio
var viewport:SubViewport
var view:SubViewportContainer
var cam:Camera3D
var world
var mode="3D"
var zoom=8.0
var focus=Vector2(0,-2)
var distance=53.0
var yaw=-.42
var pitch=.72
var grid=true
var snap=true
var names=false
var orbit=false
var pan=false
var drag=""
var offset=Vector2.ZERO
var preview=Vector2.ZERO
var moved=false
var cache=preload("res://runtime/library.gd").new()
var overlay:Control

func _ready():
	clip_contents=true
	mouse_filter=MOUSE_FILTER_STOP
	view=SubViewportContainer.new()
	view.stretch=true
	view.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	viewport=SubViewport.new()
	viewport.own_world_3d=true
	viewport.handle_input_locally=true
	view.add_child(viewport)
	cam=Camera3D.new()
	cam.fov=51
	cam.far=4000
	viewport.add_child(cam)
	overlay=Control.new()
	overlay.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	overlay.draw.connect(draw_overlay)
	resized.connect(redraw)
	refresh()

func refresh():
	if world:
		viewport.remove_child(world)
		world.queue_free()
	world=World.new()
	world.bank=cache
	viewport.add_child(world)
	world.build(studio.db.data,studio.idx,studio.db.root,false)
	if world.missing: studio.message("Recursos faltantes · "+", ".join(world.missing).left(120))
	align_camera()

func set_view(value):
	mode=value
	view.visible=mode!="2D"
	if mode=="Cenital": pitch=1.569
	if mode=="Frente": pitch=.075
	if mode=="Lado": pitch=.075
	if mode in ["Frente","Cenital"]: yaw=0
	if mode=="Lado": yaw=PI*.5
	if mode=="3D":
		pitch=.72
		yaw=-.42
	align_camera()

func align_camera():
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE if mode=="3D" else Camera3D.PROJECTION_ORTHOGONAL
	cam.size=distance
	var target=Vector3(focus.x,0,focus.y)
	cam.position=target+Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*distance
	cam.look_at(target)
	redraw()

func redraw():
	queue_redraw()
	if overlay: overlay.queue_redraw()

func project(v:Vector2) -> Vector2:
	return size*.5+(v-focus)*zoom

func ground(p:Vector2):
	if mode=="2D": return (p-size*.5)/zoom+focus
	var point=Plane(Vector3.UP).intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
	return Vector2(point.x,point.z) if point!=null else focus

func find_at(p):
	if mode!="2D": return world.pick(cam,p)
	var best=13.0
	var id=""
	for obj in world.area.objects:
		if obj.hidden: continue
		var dist=project(Vector2(obj.x,obj.z)).distance_to(p)
		if dist<best:
			best=dist
			id=obj.id
	return id

func quantize(p:Vector2):
	var a=world.area
	if snap: p=p.snapped(Vector2.ONE*.5)
	return p.clamp(Vector2(-a.width*.5,-a.depth*.5),Vector2(a.width*.5,a.depth*.5))

func _gui_input(e):
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_MIDDLE: pan=e.pressed
			MOUSE_BUTTON_RIGHT:
				orbit=e.pressed and mode=="3D"
				pan=e.pressed and mode!="3D"
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if not e.pressed: return
				var factor=1.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .87
				var before=ground(e.position)
				zoom=clampf(zoom*factor,.15,120)
				distance=clampf(distance/factor,3,2100)
				align_camera()
				focus+=before-ground(e.position)
				align_camera()
			MOUSE_BUTTON_LEFT:
				if e.pressed:
					var id=find_at(e.position)
					studio.select(id)
					var obj=Model.locate(world.area,id)
					if obj and not obj.locked:
						drag=id
						moved=false
						offset=Vector2(obj.x,obj.z)-ground(e.position)
				else:
					if drag and moved: studio.move_to(drag,preview)
					drag=""
	if e is InputEventMouseMotion:
		if pan:
			focus+=ground(e.position-e.relative)-ground(e.position)
			align_camera()
		elif orbit:
			yaw-=e.relative.x*.006
			pitch=clampf(pitch+e.relative.y*.006,.09,1.568)
			align_camera()
		elif drag and world.nodes.has(drag):
			moved=true
			preview=quantize(ground(e.position)+offset)
			world.nodes[drag].position.x=preview.x
			world.nodes[drag].position.z=preview.y
			redraw()

func _can_drop_data(_p,data):
	return data is String and studio.db.data.assets.has(data)

func _drop_data(p,data):
	studio.place(data,quantize(ground(p)))

func _draw():
	if not world or mode!="2D": return
	draw_rect(Rect2(Vector2.ZERO,size),Color("101922"))
	var a=world.area
	var corner=project(Vector2(-a.width*.5,-a.depth*.5))
	draw_rect(Rect2(corner,Vector2(a.width,a.depth)*zoom),Color(a.ground).darkened(.56))
	if a.road: draw_rect(Rect2(Vector2(project(Vector2(a.road_x-a.road_width*.5,0)).x,corner.y),Vector2(a.road_width*zoom,a.depth*zoom)),Color("958978"))
	if a.river: draw_rect(Rect2(Vector2(corner.x,project(Vector2(0,a.river_z-a.river_width*.5)).y),Vector2(a.width*zoom,a.river_width*zoom)),Color("256d87"))
	if grid:
		var step=10 if zoom<16 else 1
		for x in range(-int(a.width*.5),int(a.width*.5)+1,step):
			draw_line(project(Vector2(x,-a.depth*.5)),project(Vector2(x,a.depth*.5)),Color(1,1,1,.12))
		for z in range(-int(a.depth*.5),int(a.depth*.5)+1,step):
			draw_line(project(Vector2(-a.width*.5,z)),project(Vector2(a.width*.5,z)),Color(1,1,1,.12))
	var cols={"enemigo":"ff846e","jugador":"faf4e4","colección":"ffdc71","edificio":"d89d5d","puente":"ce915b","salida":"9ee8ff","árbol":"6bc58e"}
	for obj in a.objects:
		if obj.hidden: continue
		var pos=preview if obj.id==drag and moved else Vector2(obj.x,obj.z)
		var p=project(pos)
		if not Rect2(Vector2(-50,-50),size+Vector2(100,100)).has_point(p): continue
		var col=Color(cols.get(obj.role,"95aa97"))
		if obj.role in ["edificio","puente"]:
			var dims=Vector2(8,6) if obj.role=="edificio" else Vector2(4.6,10.8)
			draw_set_transform(p,-deg_to_rad(obj.angle),Vector2.ONE*obj.scale*zoom)
			draw_rect(Rect2(-dims*.5,dims),col)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(p,clampf(zoom*.55*obj.scale,3,13),col)
			draw_line(p,p+Vector2.UP.rotated(-deg_to_rad(obj.angle))*7,Color("132438"),1.4)
		if names: draw_string(ThemeDB.fallback_font,p+Vector2(5,-8),obj.label,0,115,12)

func draw_overlay():
	if not world or not world.nodes.has(studio.selected): return
	var node=world.nodes[studio.selected]
	if mode!="2D" and cam.is_position_behind(node.position): return
	var p=project(Vector2(node.position.x,node.position.z)) if mode=="2D" else cam.unproject_position(node.position)
	overlay.draw_arc(p,17,0,TAU,50,Color("fce190"),2.6,true)
	overlay.draw_string(ThemeDB.fallback_font,p+Vector2(21,-12),Model.locate(world.area,studio.selected).label,0,170,15,Color("fff4c1"))
