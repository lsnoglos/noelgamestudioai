extends Node3D
const Kit=preload("res://runtime/arsenal.gd")
const Sites=[Vector2(0,42),Vector2(-24,24),Vector2(0,24),Vector2(24,-24),Vector2(24,-48),Vector2(0,-48),Vector2(48,-96)]
const TITLES=["ARSENAL","REFUGIO","HEODRA","LA UNIÓN","LA RECOLECCIÓN","PARANINFO · UNAN","SAN JUAN"]
var batches={}
var fires=[]
var rng=RandomNumberGenerator.new()
var world_env
var flame_batch
var flame_transforms=[]
func block(p,s,c,angle=0.0,roll=0.0):
	if not batches.has(c): batches[c]=[]
	batches[c].append(Transform3D(Basis(Vector3.UP,angle)*Basis(Vector3.FORWARD,roll)*Basis.from_scale(s),p))

func bake():
	for c in batches:
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		if c in ["494348","605758","ff8238"]:
			var cloud=SphereMesh.new()
			cloud.radial_segments=7
			cloud.rings=4
			cloud.height=1
			cloud.radius=.51
			m.mesh=cloud
			if c=="ff8238":
				flame_batch=m
				flame_transforms=batches[c]
		else: m.mesh=BoxMesh.new()
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(c)
		if c in ["ff8238","68fff1","ffe2a2"]:
			mat.emission_enabled=true
			mat.emission=Color(c)
		m.mesh.material=mat
		m.instance_count=batches[c].size()
		for i in m.instance_count: m.set_instance_transform(i,batches[c][i])
		var inst=MultiMeshInstance3D.new()
		inst.multimesh=m
		add_child(inst)
	batches.clear()

func prop(id,p):
	var root=Node3D.new()
	add_child(root)
	root.position=p
	for part in Kit.recipe(id).parts:
		var s=Vector3(part.size[0],part.size[1],part.size[2])
		var mesh
		if part.shape=="sphere":
			mesh=SphereMesh.new()
			mesh.radial_segments=10
			mesh.rings=5
			mesh.radius=s.z*.5
			mesh.height=s.y
		elif part.shape=="cylinder":
			mesh=CylinderMesh.new()
			mesh.radial_segments=14
			mesh.rings=1
			mesh.top_radius=s.x*.5
			mesh.bottom_radius=s.x*.5
			mesh.height=s.y
		else:
			mesh=BoxMesh.new()
			mesh.size=s
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(part.color)
		mesh.material=mat
		for j in part.copies:
			var obj=MeshInstance3D.new()
			obj.mesh=mesh
			if part.shape=="sphere": obj.scale.x=s.x/s.z
			root.add_child(obj)
			obj.position=Vector3(part.at[0],part.at[1],part.at[2])+s.y*.5*Vector3.UP+Vector3(part.step[0],part.step[1],part.step[2])*j
	return root

func sign_at(p,title):
	var label=Label3D.new()
	label.text=title
	label.font_size=54
	label.pixel_size=.009
	label.outline_size=12
	label.modulate=Color("ffe2a2")
	label.position=p
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)

func church(p,yellow=false):
	var c="db9d36" if yellow else "d5c4a7"
	block(p+Vector3(0,4,-4),Vector3(13,8,8),c)
	for side in [-1,1]:
		var base=p+Vector3(5.7*side,0,0)
		block(base+Vector3.UP*6,Vector3(3.2,12,3),c)
		for y in [4,8,11,12]: block(base+Vector3.UP*y,Vector3(3.6,.28,3.45),"f7dfb6")
		block(base+Vector3(0,9.5,1.54),Vector3(1.35,2,.12),"342b30")
		dome(base+Vector3.UP*12,1.55)
		for x in [1.75,3.7]:
			block(p+Vector3(x*side,3.6,.21),Vector3(.5,7.2,.7),"f7dfb6")
	for x in [-2.7,0,2.7]:
		block(p+Vector3(x,1.9,.08),Vector3(1.8,3.8,.2),"35272b")
		for j in 9:
			var a=PI*j/8
			block(p+Vector3(x+cos(a),3.8+sin(a),.25),Vector3(.32,.48,.35),"f7dfb6",0,-a)
	for i in 6: block(p+Vector3(0,8+i*.43,0),Vector3(9-i*1.3,.48,.7),c)
	block(p+Vector3(0,11,0),Vector3(.23,2,.25),"342b30")
	block(p+Vector3(0,11.35,0),Vector3(1.35,.22,.25),"342b30")
	for i in 9: block(p+Vector3(i-4,.08,1.6),Vector3(.94,.12,2.5),"9e9384",rng.randf_range(-.12,.12))

func dome(p,r):
	var n=MeshInstance3D.new()
	var sphere=SphereMesh.new()
	sphere.radius=r
	sphere.height=r*2
	sphere.radial_segments=12
	sphere.rings=6
	sphere.material=StandardMaterial3D.new()
	n.mesh=sphere
	n.position=p
	add_child(n)

func burn(p):
	fires.append(p)
	for j in 5:
		block(p+Vector3(rng.randf()-.5,.5+j*.31,rng.randf()-.5),Vector3(.35,1.3,.38),"ff8238",0,rng.randf()-.5)
	for j in 6:
		block(p+Vector3(.45*j,2+j*1.18,0),Vector3.ONE*(1.55+.44*j),"494348" if j%2 else "605758",j,.47*j)

func build():
	rng.seed=1729
	world_env=WorldEnvironment.new()
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("c58165")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffddc5")
	env.ambient_light_energy=.64
	env.fog_enabled=true
	env.fog_density=.019
	env.fog_light_color=Color("be8069")
	world_env.environment=env
	add_child(world_env)
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-39,-28,0)
	sun.light_color=Color("ffcd96")
	sun.light_energy=1.32
	block(Vector3(0,-.14,-24),Vector3(240,.25,250),"45444a")
	for x in range(-2,3):
		for z in range(-5,3):
			var p=Vector3(x*24+12,0,z*24+12)
			block(p,Vector3(17,.21,17),"857970")
			if Vector2i(x,z) in [Vector2i(-1,-1),Vector2i(0,-3),Vector2i(2,-5)]:
				for t in [-5,5]:
					block(p+Vector3(t,2,3),Vector3(.6,4,.65),"50372a")
					block(p+Vector3(t,4,3),Vector3(3,3,3),"646538",.3)
				burn(p+Vector3(5,2,3))
				continue
			for side in [-1,1]:
				var b=p+Vector3(4*side,0,0)
				var h=rng.randf_range(3.8,7.4)
				var c=["b86c52","ba9863","829594","d4ac89","997366"][rng.randi_range(0,4)]
				block(b+Vector3.UP*h*.5,Vector3(7.94,h,15),c)
				block(b+Vector3.UP*h,Vector3(8.2,.4,15.6),"763f37",0,rng.randf_range(-.12,.12))
				for k in [-1,1]:
					block(b+Vector3(0,1.55,k*7.52),Vector3(1.8,3.1,.18),"362e35")
					for l in [-1,1]:
						block(b+Vector3(2.6*l,2,7.56*k),Vector3(1.45,1.85,.2),"393740")
						block(b+Vector3(3.98*k,2,4*l),Vector3(.14,2,2),"393740")
				for edge in [-1,1]:
					block(b+Vector3(0,h-.49,edge*7.72),Vector3(8,.21,.55),"f7dfb6")
					for column in [-3.68,-1.23,1.23,3.68]:
						block(b+Vector3(column,1.8,edge*7.69),Vector3(.22,3.62,.26),"d5c4a7")
				if rng.randf()<.27:
					burn(b+Vector3(0,h,1))
					for j in 8:
						block(b+Vector3(rng.randf_range(-3,3),.22,8.18),Vector3(.6,.5,.45),"763f37",j,j*.81)
					block(b+Vector3(0,2.4,7.77),Vector3(3.56,.24,.15),"50372a",0,.4)
			for j in 6:
				block(p+Vector3(-12,.001,j*3-8),Vector3(.13,.02,1.32),"cbb690")
				block(p+Vector3(j*3-9,.004,-12),Vector3(.12,.025,rng.randf_range(.45,2.4)),"261f26",j)
			if (x+z)%2==0:
				block(p+Vector3(-8,2,-8),Vector3(.48,4,.5),"50372a")
				block(p+Vector3(-8,4,-8),Vector3(2.5,3,2.8),"646538")
				burn(p+Vector3(-8,2,-8))
	church(Vector3(-14,0,-5))
	church(Vector3(33,0,-53),true)
	church(Vector3(57,0,-101))
	sign_at(Vector3(-14,5,-3),"CATEDRAL  /  PARQUE CENTRAL")
	for i in range(1,7):
		var a=Sites[i]
		var p=Vector3(a.x+8,0,a.y-4)
		sign_at(p+Vector3(0,4,1),TITLES[i])
		if i in [1,2,3,5]:
			block(p+Vector3(2,3.3,-1),Vector3(12,6.6,2),"aa835d" if i==1 else "cabdab")
			block(p+Vector3(2,1.6,.1),Vector3(11.6,3.2,.2),"254350")
			for j in 7: block(p+Vector3(j*1.9-3.7,1.7,.26),Vector3(.14,3.4,.14),"ede1c1")
			if i==2:
				for s in [Vector3(2,.44,.3),Vector3(.44,2,.3)]: block(p+Vector3(0,5.5,0),s,"ae332b")
			if i==5:
				burn(p+Vector3(-3,0,3))
				block(p+Vector3(2,5,.1),Vector3(11,1.85,.16),"342b30")
	for j in 12:
		var pos=Vector3((j%3-1)*24+2.7,0,38-j*11)
		var car=prop(0 if j==3 else (1 if j==1 else 2),pos)
		if j%3==0:
			car.rotation.z=PI
			car.position.y=1.79
			burn(pos)
	sign_at(Vector3(31,4,-4),"MERCADO CENTRAL")
	for i in 3: sign_at(Vector3(17,3,-26-i*8),["EL GALLO MÁS GALLO","BANCOS","TROPICÓN"][i])
	bake()

func flicker(t,eye):
	if not flame_batch: return
	for j in flame_transforms.size():
		var a=flame_transforms[j]
		if eye.distance_squared_to(a.origin)>1300: continue
		a.basis.y*=1.15+.48*sin(t*9+j*3.7)
		a.origin.x+=.15*cos(t*7+j)
		flame_batch.set_instance_transform(j,a)
