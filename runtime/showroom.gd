extends Node3D
## A reusable turntable for a vehicle or a model, centred on its floor contact.
var environment=Environment.new()

func surface(color,metal=.2,shine=.34,glow=0.0):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.metallic=metal
	mat.roughness=shine
	if glow>0:
		mat.emission_enabled=true
		mat.emission=Color(color)
		mat.emission_energy_multiplier=glow
	return mat

func piece(shape,mat,pos,angle=0.0):
	var obj=MeshInstance3D.new()
	obj.mesh=shape
	obj.material_override=mat
	obj.position=pos
	obj.rotation.y=angle
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	return obj

func setup(source):
	environment=source.duplicate()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("141d31")
	environment.fog_enabled=false
	environment.ambient_light_energy=.62
	environment.ambient_light_color=Color("cadbfa")
	var led=surface("66e9fb",.33,.26,1.2)
	var warm=surface("ffc469",.34,.2,1.6)
	var steel=surface("384962",.55,.28)
	var floor_mesh=CylinderMesh.new()
	floor_mesh.top_radius=3.9
	floor_mesh.bottom_radius=4.12
	floor_mesh.height=.34
	piece(floor_mesh,steel,Vector3(0,-.18,0))
	for radius in [3.67,4.01,6.2,8.6]:
		var trim=TorusMesh.new()
		trim.inner_radius=radius-.026
		trim.outer_radius=radius+.026
		piece(trim,warm if radius==4.01 else led,Vector3(0,-.012 if radius<4 else (-.145 if radius<5 else -.358),0))
	var ground=PlaneMesh.new()
	ground.size=Vector2(44,44)
	piece(ground,surface("243045",.38,.18),Vector3(0,-.36,0))
	var panel=BoxMesh.new()
	panel.size=Vector3(4.45,8.0,.16)
	var lamp=BoxMesh.new()
	lamp.size=Vector3(.118,5,.28)
	var stripe=BoxMesh.new()
	stripe.size=Vector3(4.33,.082,.31)
	for j in 16:
		var angle=TAU*j/16
		var dir=Vector3(sin(angle),0,cos(angle))
		piece(panel,steel,dir*11+Vector3.UP*3.5,angle)
		piece(lamp,led if j%3 else warm,dir*10.92+Vector3.UP*3.1,angle)
		piece(stripe,warm,dir*10.91+Vector3.UP*.34,angle)
	for s in [-1,1]:
		var light=OmniLight3D.new()
		light.position=Vector3(s*2.9,3.4,s*1.8)
		light.light_color=Color("ffda9c" if s>0 else "93e7ff")
		light.light_energy=5.8
		light.omni_range=7.8
		add_child(light)
