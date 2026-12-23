extends SubViewportContainer
const Library=preload("res://runtime/library.gd")
var view=SubViewport.new()
var lens=Camera3D.new()
var focus=Vector3.ZERO
var orbit=Vector2(.52,.31)
var radius=3.0
var zoom=1.0
var offset=Vector3.ZERO
var content
var player
var metadata={}

func _ready():
	stretch=true
	custom_minimum_size=Vector2(285,235)
	mouse_filter=MOUSE_FILTER_STOP
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	view.add_child(lens)
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.background_color=Color("162332")
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color("e3ecfe")
	lens.environment.ambient_light_energy=.69
	lens.fov=42
	lens.near=.002
	lens.far=3000
	for i in 2:
		var light=DirectionalLight3D.new()
		light.rotation_degrees=[Vector3(-48,-38,0),Vector3(-27,137,0)][i]
		light.light_color=[Color("fff1d8"),Color("b3e9ff")][i]
		light.light_energy=[1.48,1.16][i]
		view.add_child(light)
	resized.connect(position_view)
	position_view()

func position_view():
	if not is_inside_tree(): return
	var front=Vector3(sin(orbit.x)*cos(orbit.y),sin(orbit.y),cos(orbit.x)*cos(orbit.y))
	var distance=radius*1.58*zoom*maxf(1,size.y/maxf(1,size.x))
	lens.position=focus+offset+front*distance
	lens.look_at(focus+offset)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if player and player.is_playing() else SubViewport.UPDATE_ONCE

func load_asset(path):
	var lib=Library.new()
	var next=lib.decode(path)
	if not next: return false
	if content: content.free()
	content=next
	view.add_child(content)
	metadata=lib.metadata
	player=Library.animator(content)
	var first=true
	var bounds=AABB()
	for child in content.find_children("*","MeshInstance3D",true,false):
		if not child.mesh: continue
		var box=child.global_transform*child.get_aabb()
		bounds=box if first else bounds.merge(box)
		first=false
	focus=bounds.get_center()
	radius=maxf(.05,bounds.size.length())
	reset()
	return true

func reset():
	orbit=Vector2(.52,.31)
	offset=Vector3.ZERO
	zoom=1
	position_view()

func play(clip):
	if not player: return
	if clip=="Detener": player.stop()
	elif player.has_animation(clip):
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
		player.play(clip)
	position_view()

func _gui_input(e):
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(.12,zoom*.87)
		elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(6,zoom*1.15)
		elif e.double_click: reset()
	elif e is InputEventMouseMotion:
		if e.button_mask&MOUSE_BUTTON_MASK_LEFT:
			orbit.x-=e.relative.x*.01
			orbit.y=clampf(orbit.y+e.relative.y*.01,-1.55,1.55)
		elif e.button_mask&(MOUSE_BUTTON_MASK_RIGHT|MOUSE_BUTTON_MASK_MIDDLE):
			offset+=(lens.basis.y*e.relative.y-lens.basis.x*e.relative.x)*radius*zoom/maxf(size.y,1)
		else: return
	else: return
	position_view()
	accept_event()
