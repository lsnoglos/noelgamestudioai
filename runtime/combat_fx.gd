extends Node3D
## Local presentation of fictional energy pulses. Gameplay is resolved separately.
var weapon:Node3D
var light:OmniLight3D
var glow:MeshInstance3D
var materials=[]
var age=0.0

func material(color,energy=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=.65 if energy==0 else .1
	m.roughness=.28
	if energy>0:
		m.emission_enabled=true
		m.emission=color
		m.emission_energy_multiplier=energy
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func part(parent,dimensions,at,mat):
	var node=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=dimensions
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	node.position=at
	return node

func build(camera):
	weapon=Node3D.new()
	camera.add_child(weapon)
	weapon.position=Vector3(.28,-.28,-.62)
	var alloy=material(Color("344d68"))
	var dark=material(Color("101b2c"))
	var trim=material(Color("8eacba"))
	var neon=material(Color("56eaff"),2.0)
	materials=[neon]
	part(weapon,Vector3(.19,.14,.62),Vector3.ZERO,alloy)
	part(weapon,Vector3(.15,.09,.52),Vector3(0,.10,-.04),dark)
	part(weapon,Vector3(.13,.10,.24),Vector3(0,-.06,-.32),trim)
	part(weapon,Vector3(.08,.17,.10),Vector3(0,-.12,.14),dark)
	for side in [-1,1]:
		part(weapon,Vector3(.014,.043,.43),Vector3(.103*side,.012,-.03),neon)
		for i in 4:
			part(weapon,Vector3(.025,.07,.035),Vector3(.102*side,.025,-.22+i*.08),trim)
	part(weapon,Vector3(.09,.045,.09),Vector3(0,.17,-.05),neon)
	glow=MeshInstance3D.new()
	var ball=SphereMesh.new()
	ball.radius=.09
	ball.height=.18
	glow.mesh=ball
	glow.material_override=neon
	weapon.add_child(glow)
	glow.position=Vector3(0,0,-.46)
	glow.hide()
	light=OmniLight3D.new()
	weapon.add_child(light)
	light.position=glow.position
	light.omni_range=3.5
	light.light_energy=0
	light.shadow_enabled=false

func update_view(state,moving,dt):
	if not is_instance_valid(weapon): return
	age+=dt*(8 if moving else 2)
	weapon.visible=state.first_person and state.armed
	var recoil=state.recoil
	weapon.position=Vector3(.28+sin(age)*.008,-.28+cos(age*2)*(.012 if moving else .003),-.62+recoil*.075)
	weapon.rotation.x=recoil*.09
	if state.reload_left>0: weapon.rotation.z=-.45*sin(PI*state.reload_left/state.reload_time)
	else: weapon.rotation.z=0
	for m in materials:
		m.albedo_color=state.color()
		m.emission=state.color()
	glow.visible=recoil>.7 and state.effects>0
	light.light_color=state.color()
	light.light_energy=recoil*state.effects*2.5

func pulse(parent,from:Vector3,to:Vector3,color:Color,strength:float,hit:bool):
	var delta=to-from
	if delta.length()<.02: return
	var holder=Node3D.new()
	parent.add_child(holder)
	holder.global_position=(from+to)*.5
	holder.quaternion=Quaternion(Vector3.UP,delta.normalized())
	var core=MeshInstance3D.new()
	var mesh=CylinderMesh.new()
	mesh.top_radius=.013*strength
	mesh.bottom_radius=.013*strength
	mesh.height=delta.length()
	mesh.radial_segments=6
	core.mesh=mesh
	core.material_override=material(color,2.5)
	holder.add_child(core)
	var halo=MeshInstance3D.new()
	var outer=CylinderMesh.new()
	outer.top_radius=.035*strength
	outer.bottom_radius=.035*strength
	outer.height=delta.length()
	outer.radial_segments=8
	halo.mesh=outer
	var mat=material(color,1.4)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(color.r,color.g,color.b,.28)
	halo.material_override=mat
	holder.add_child(halo)
	var timer=holder.get_tree().create_timer(.09)
	timer.timeout.connect(holder.queue_free)
	if not hit: return
	var sparks=CPUParticles3D.new()
	parent.add_child(sparks)
	sparks.global_position=to
	sparks.amount=clampi(roundi(16*strength),8,48)
	sparks.lifetime=.32
	sparks.one_shot=true
	sparks.explosiveness=1
	sparks.direction=Vector3.UP
	sparks.spread=180
	sparks.initial_velocity_min=1
	sparks.initial_velocity_max=5
	sparks.gravity=Vector3(0,-6,0)
	var shard=SphereMesh.new()
	shard.radius=.035
	shard.height=.07
	shard.radial_segments=4
	shard.rings=2
	shard.material=material(color,2)
	sparks.mesh=shard
	sparks.emitting=true
	sparks.finished.connect(sparks.queue_free)
