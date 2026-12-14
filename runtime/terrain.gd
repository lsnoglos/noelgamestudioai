extends RefCounted
## Surface and collision are built from the same dimensions, in metres.
static func material(color:Color,rough=0.84):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.roughness=rough
	return mat

static func collider(body:Node3D,params:Array):
	var col=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=Vector3(params[3],params[4],params[5])
	col.shape=box
	col.position=Vector3(params[0],params[1],params[2])
	body.add_child(col)

static func slab(parent:Node3D,center:Vector3,size:Vector3,mat,solid=false):
	var inst=MeshInstance3D.new()
	inst.mesh=BoxMesh.new()
	inst.mesh.size=size
	inst.material_override=mat
	inst.position=center
	parent.add_child(inst)
	if solid:
		var body=StaticBody3D.new()
		inst.add_child(body)
		collider(body,[0,0,0,size.x,size.y,size.z])
	return inst

static func scatter(parent:Node3D,mesh:Mesh,poses:Array,colors:Array):
	if poses.is_empty(): return
	var group=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		mm.set_instance_color(i,colors[i])
	group.multimesh=mm
	parent.add_child(group)

static func build(parent:Node3D,a:Dictionary):
	var grass=material(Color(a.ground))
	var w=float(a.width)
	var d=float(a.depth)
	var banks=[[-d/2,d/2]]
	if a.river:
		var from=maxf(-d/2,a.river_z-a.river_width*.5)
		var to=minf(d/2,a.river_z+a.river_width*.5)
		banks=[[-d/2,from],[to,d/2]]
		var water=material(Color("288fa1"),.2)
		water.metallic=.18
		if preload("res://runtime/capsules.gd").find(a,"water")>=0: water=preload("res://runtime/surfaces.gd").sea(a)
		slab(parent,Vector3(0,-.23,a.river_z),Vector3(w,.12,a.river_width),water)
		slab(parent,Vector3(0,-.97,a.river_z),Vector3(w,.5,a.river_width),grass,true)
		var foam=material(Color("81cec3"))
		for i in 2:
			slab(parent,Vector3(0,-.16,banks[i][1-i]),Vector3(w,.03,.23),foam)
	for pair in banks:
		if pair[1]<=pair[0]: continue
		slab(parent,Vector3(0,-.55,(pair[1]+pair[0])*.5),Vector3(w,1.1,pair[1]-pair[0]),grass,true)
	var rng=RandomNumberGenerator.new()
	rng.seed=304
	var poses=[]
	var colors=[]
	if (a.road or preload("res://runtime/capsules.gd").find(a,"city")>=0) and preload("res://runtime/capsules.gd").find(a,"surface")>=0:
		for pair in banks:
			if pair[1]>pair[0]: slab(parent,Vector3(a.road_x,.002,(pair[0]+pair[1])*.5),Vector3(a.road_width,.012,pair[1]-pair[0]),preload("res://runtime/surfaces.gd").asphalt(a,true))
	elif a.road:
		var rw=a.road_width
		var steps=clampi(int(rw/.88),2,18)
		var stone=BoxMesh.new()
		stone.size=Vector3(1,.037,1)
		stone.material=material(Color.WHITE)
		stone.material.vertex_color_use_as_albedo=true
		for j in int(d/.68):
			var z=j*.68-d*.5+.34
			if a.river and abs(z-a.river_z)<a.river_width*.5: continue
			for i in steps:
				var width=float(rw)/steps
				var pos=Vector3(a.road_x+(i-steps*.5+.32+.35*(j%2))*width,0,z)
				poses.append(Transform3D(Basis(Vector3.UP,rng.randf_range(-.055,.055)).scaled(Vector3(width*.95,1,.63)),pos))
				colors.append(Color("b4a898").darkened(rng.randf_range(0,.33)))
		scatter(parent,stone,poses,colors)
	# Three bent blades per tuft, batched into one draw call.
	poses=[]
	colors=[]
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var dir=Vector3.RIGHT.rotated(Vector3.UP,i*2.1)
		st.add_vertex(dir*-.08)
		st.add_vertex(dir*.08)
		st.add_vertex(dir*.22+Vector3.UP*(.21+.03*i))
	st.generate_normals()
	var blades=st.commit()
	var m=material(Color.WHITE)
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	blades.surface_set_material(0,m)
	for i in mini(9500,int(w*d*.5)):
		var x=rng.randf_range(-w/2,w/2)
		var z=rng.randf_range(-d/2,d/2)
		if (a.road and abs(x-a.road_x)<a.road_width*.55) or (a.river and abs(z-a.river_z)<a.river_width*.5): continue
		poses.append(Transform3D(Basis(Vector3.UP,x).scaled(Vector3.ONE*rng.randf_range(.6,2.1)),Vector3(x,0,z)))
		colors.append(Color(a.ground).darkened(rng.randf_range(.02,.31)))
	scatter(parent,blades,poses,colors)
