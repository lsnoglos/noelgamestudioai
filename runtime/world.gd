extends Node3D
const Library=preload("res://runtime/library.gd")
const Terrain=preload("res://runtime/terrain.gd")
var bank=Library.new()
var nodes={}
var area:Dictionary
var missing=[]
var terrain:Node3D
var light:DirectionalLight3D
var environment:WorldEnvironment

func build(d:Dictionary,index:int,root:String,playing:bool):
	area=d.levels[index]
	terrain=Node3D.new()
	add_child(terrain)
	Terrain.build(terrain,area)
	light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-52,-38,0)
	light.light_energy=area.sun*.35
	light.light_color=Color("fff0d4")
	light.shadow_enabled=d.graphics.shadows
	light.directional_shadow_max_distance=60
	add_child(light)
	environment=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color("446a9c")
	sky.sky_horizon_color=Color("c3dedb")
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d5e3ff")
	env.ambient_light_energy=.62
	env.fog_enabled=true
	env.fog_light_color=Color("b6d4d0")
	env.fog_density=.006
	environment.environment=env
	add_child(environment)
	var rig=preload("res://runtime/look.gd").new()
	add_child(rig)
	rig.setup(d,area,env,light,playing)
	for obj in area.objects:
		if not obj.hidden: spawn(d,obj,root,playing)

func spawn(d,obj,root,playing):
	var entry=d.assets[obj.asset]
	var model=bank.fetch(entry,root)
	if not model:
		missing.append(entry.file)
		return
	var actor=obj.role in ["jugador","enemigo"]
	var height=clampf(obj.components.get("height",1.75),.65,3.5)
	var body:Node3D
	if actor and playing:
		body=CharacterBody3D.new()
		var capsule=CapsuleShape3D.new()
		capsule.radius=.36*height/1.75
		capsule.height=height
		var col=CollisionShape3D.new()
		col.shape=capsule
		col.position.y=height*.5
		body.add_child(col)
		body.floor_snap_length=.24
		body.floor_max_angle=.91
	else:
		body=StaticBody3D.new()
		if obj.role in ["árbol","sólido","edificio","puente"]:
			for box in entry.get("boxes",[[0,.7,0,1.2,1.4,1.2]]): Terrain.collider(body,box)
		if not playing and body.get_child_count()==0: Terrain.collider(body,[0,.88,0,1,1.76,1])
	body.set_meta("id",obj.id)
	body.name="i_"+obj.id
	add_child(body)
	model.name="Art"
	body.add_child(model)
	if actor and obj.components.has("height"): model.scale*=height/1.75
	if actor and entry.get("author")=="Kay Lousberg": model.rotation.y=PI
	bank.appearance(model,obj,d.graphics,root)
	for mi in model.find_children("*","MeshInstance3D",true,false):
		mi.visibility_range_end=d.graphics.distance if playing else 0.0
	nodes[obj.id]=body
	place(obj)
	if actor: Library.animate(body,obj,"idle")
	elif playing and entry.get("ambient_clip","")!="":
		Library.animate(body,{"animations":{"idle":entry.ambient_clip}},"idle")

func place(obj):
	if not nodes.has(obj.id): return
	var body=nodes[obj.id]
	body.position=Vector3(obj.x,obj.y,obj.z)
	body.rotation.y=deg_to_rad(obj.angle)
	body.scale=Vector3.ONE*obj.scale

func pick(cam:Camera3D,p:Vector2):
	var ray=cam.project_ray_origin(p)
	var query=PhysicsRayQueryParameters3D.create(ray,ray+cam.project_ray_normal(p)*4000)
	var hit=get_world_3d().direct_space_state.intersect_ray(query)
	return hit.collider.get_meta("id","") if hit else ""
