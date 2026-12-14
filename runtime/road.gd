extends Node3D
## Render a moving window along the road. Never instantiate kilometres of scenery.
const Library=preload("res://runtime/library.gd")
const Drive=preload("res://runtime/drive.gd")
const Terrain=preload("res://runtime/terrain.gd")
const SKY=["528bc9","509cdd","26a6da","793f60"]
const HORIZON=["ffe2b3","fff0c7","ffeac4","ffad64"]
var bank=Library.new()
var drive
var data
var folder
var area
var hero
var shadow
var cam
var road
var chunk=-1000
var props=[]
var traffic={}
var particles
var time=0.0
var shake=0.0
const C=preload("res://runtime/capsules.gd")
const Surfaces=preload("res://runtime/surfaces.gd")
var water
var rig
var theme_index
static var heart_icon:Texture2D
# The mobile fallback font does not always include arrows and heart glyphs.
static func heart_texture():
	if heart_icon: return heart_icon
	var img=Image.create(96,96,false,Image.FORMAT_RGBA8)
	for row in 96:
		for col in 96:
			var x=(col-47.5)/38.0
			var y=(51.5-row)/38.0
			var q=x*x+y*y-1
			if q*q*q<=x*x*y*y*y:
				img.set_pixel(col,row,Color("ff456b") if y<.67 or x>-.32 else Color("ffacb8"))
	img.generate_mipmaps()
	heart_icon=ImageTexture.create_from_image(img)
	return heart_icon

var rust
var showroom
var headlight

func model(key):
	var item=bank.fetch(data.assets[key],folder)
	if item:
		add_child(item)
		return item
	var empty=Node3D.new()
	add_child(empty)
	push_warning("No se pudo leer la malla "+key)
	return empty

func build(doc,path,index,state):
	data=doc
	folder=path
	area=doc.levels[index]
	drive=state
	theme_index=Drive.BIOMES.find(area.course.biome)
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-34,0)
	sun.light_energy=area.sun*.68
	sun.light_color=Color("ffeed2")
	sun.shadow_enabled=doc.graphics.shadows
	sun.directional_shadow_max_distance=48
	add_child(sun)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	var sky=ProceduralSkyMaterial.new()
	sky.sky_top_color=Color(SKY[theme_index])
	sky.sky_horizon_color=Color(HORIZON[theme_index])
	sky.sky_curve=.19
	sky.sun_angle_max=9
	env.sky.sky_material=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dce7ff")
	env.ambient_light_energy=.69
	env.fog_enabled=true
	env.fog_density=.004
	env.fog_light_color=Color(HORIZON[theme_index])
	var world=WorldEnvironment.new()
	world.environment=env
	add_child(world)
	rig=preload("res://runtime/look.gd").new()
	add_child(rig)
	rig.setup(doc,area,env,sun,true)
	cam=Camera3D.new()
	cam.far=295
	cam.current=true
	add_child(cam)
	road=MeshInstance3D.new()
	add_child(road)
	var asphalt=StandardMaterial3D.new()
	asphalt.vertex_color_use_as_albedo=true
	asphalt.vertex_color_is_srgb=true
	asphalt.cull_mode=BaseMaterial3D.CULL_DISABLED
	asphalt.roughness=.98
	road.material_override=Surfaces.asphalt(area) if C.find(area,"surface")>=0 else asphalt
	if C.find(area,"water")>=0:
		water=MeshInstance3D.new()
		water.material_override=Surfaces.sea(area,true)
		water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(water)
	for item in area.objects:
		if item.hidden or item.role=="jugador": continue
		if batch(item): continue
		for copy in range(ceili(220.0/area.depth)):
			var node=model(item.asset)
			node.scale=Vector3.ONE*item.scale
			bank.appearance(node,item,doc.graphics,path)
			props.append([node,item,copy])
	for group in batches.values():
		for part in group.parts: part[0].instance_count=group.items.size()*ceili(220.0/area.depth)
	hero=model(drive.car.asset)
	bank.appearance(hero,drive.car,doc.graphics,path)
	hero.scale=Vector3.ONE*drive.car.scale
	if C.find(area,"light")>=0:
		headlight=SpotLight3D.new()
		headlight.position=Vector3(0,.8,-1.95)
		headlight.rotation_degrees.x=-8
		headlight.spot_range=25
		headlight.spot_angle=38
		headlight.spot_attenuation=1.3
		headlight.light_color=Color("fff4d3")
		headlight.light_energy=11
		hero.add_child(headlight)
	shadow=MeshInstance3D.new()
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(3.56,5.93)*drive.car.scale
	var shade=StandardMaterial3D.new()
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var blob=GradientTexture2D.new()
	blob.gradient=Gradient.new()
	blob.gradient.colors=PackedColorArray([Color("040812ef"),Color("04081200")])
	blob.fill=GradientTexture2D.FILL_RADIAL
	blob.fill_from=Vector2(.5,.5)
	blob.fill_to=Vector2(1,.5)
	shade.albedo_texture=blob
	shadow.material_override=shade
	add_child(shadow)
	particles=CPUParticles3D.new()
	particles.emitting=false
	particles.one_shot=true
	particles.explosiveness=.91
	particles.amount=32
	particles.lifetime=.54
	particles.spread=75
	particles.direction=Vector3.UP
	particles.initial_velocity_min=2
	particles.initial_velocity_max=8
	particles.gravity=Vector3(0,-12,0)
	particles.mesh=SphereMesh.new()
	particles.mesh.radius=.078
	particles.mesh.height=.156
	add_child(particles)
	refresh_car()
	frame(0,"menu")

func rust_map():
	if rust: return rust
	var img=Image.create(128,128,false,Image.FORMAT_RGB8)
	var noise=FastNoiseLite.new()
	noise.seed=1979
	noise.frequency=.053
	noise.fractal_octaves=5
	for y in 128:
		for x in 128:
			var n=noise.get_noise_2d(x,y)
			var c=Color.WHITE.darkened(clampf(n*.17,0,.13))
			if n< -.285: c=Color("99401c").lerp(Color("3a1e19"),clampf((-n-.16)*2,0,1))
			img.set_pixel(x,y,c)
	img.generate_mipmaps()
	rust=ImageTexture.create_from_image(img)
	return rust

func finish_car(node,col,parts):
	for piece in node.find_children("*","MeshInstance3D",true,false):
		if piece.name.begins_with("Sport"): piece.visible=parts[9]>0
		if not piece.name.begins_with("Paint"): continue
		var source=piece.get_surface_override_material(0)
		if not source: source=piece.mesh.surface_get_material(0)
		if source and not source is BaseMaterial3D: continue
		var paint=source.duplicate() if source else Terrain.material(col,.35)
		paint.albedo_color=col
		if not paint.roughness_texture: paint.roughness=.17 if parts[7] else .37
		if not paint.metallic_texture: paint.metallic=.67 if parts[7] else .32
		if parts[8]==0:
			paint.albedo_color=col.lerp(Color("d8c7b3"),.37)
			if not paint.albedo_texture: paint.albedo_texture=rust_map()
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		piece.material_override=paint

func refresh_car():
	var parts=drive.wallet.parts
	finish_car(hero,Color(Drive.COLORS[int(parts[6])]) if parts[6] else Color(drive.car.paint),parts)

func point(x,y,s):
	return Vector3(drive.curve(s)+x+area.road_x,y,-s)

func ribbon(st,s,t,x0,x1,y,color,kind=2.0):
	st.set_uv2(Vector2(kind,0))
	st.set_color(color)
	st.set_normal(Vector3.UP)
	var pts=[point(x0,y,s),point(x1,y,s),point(x1,y,t),point(x0,y,t)]
	for i in [0,1,2,0,2,3]:
		st.set_uv(Vector2(x0 if i in [0,3] else x1,s if i<2 else t))
		st.add_vertex(pts[i])

func pavement():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var waves=SurfaceTool.new()
	if water: waves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ground=Color(area.ground)
	var width=area.road_width*.5
	for j in range(chunk-8,chunk+60):
		var s=j*4.0
		var t=s+4
		ribbon(st,s,t,-180,width+5 if water else 180,-.14,ground,0)
		if water:
			for k in 4:
				ribbon(waves,s+k,s+k+1,width+3.5,180,-.015,Color.WHITE)
		elif theme_index==2:
			ribbon(st,s,t,width+4,180,-.01,Color("1899bd") if j%3 else Color("1a9cbb"))
			ribbon(st,s,t,width+3.5,width+4.4,.005,Color("b6f3f1"))
			ribbon(st,s,t,width+6,width+10,.005,Color("41cbbc"))
		ribbon(st,s,t,-width,width,0,Color("3b424e") if j%3 else Color("39404c"),1)
		for side in [-1,1]:
			var x=side*width
			if C.find(area,"city")>=0:
				ribbon(st,s,t,x,x+side*6.4,.012,Color("888c9c"),3)
				ribbon(st,s,t,x+side*.48,x+side*.59,.026,Color("35364a"))
				if posmod(j,12)==2:
					for k in 7:
						ribbon(st,s,t,side*(.2+k*.89),side*(.75+k*.89),.02,Color("d7dce6"))
			ribbon(st,s,t,x,x+side*.46,.016,Color("f5ede0") if j%2 else Color("e95c39"))
			ribbon(st,s,t,x-side*.41,x-side*.29,.017,Color("ffde77"))
			if j%2==0: ribbon(st,s,t,side*1.94,side*2.08,.016,Color("fff8db"))
		if absf(s-drive.course.length)<2.1:
			for i in 24:
				for k in 2:
					var x=-width+i*width/12
					ribbon(st,s+k*.55,s+k*.55+.55,x,x+width/12,.026,Color.WHITE if (i+k)%2 else Color.BLACK)
	road.mesh=st.commit()
	if water: water.mesh=waves.commit()

func obstacle(o):
	var node=model(o.asset)
	if o.kind=="car":
		finish_car(node,Color(Drive.COLORS[o.id%8]),[0,0,0,0,0,0,0,1,1,o.id%2])
		if o.heart:
			var heart=Sprite3D.new()
			heart.texture=heart_texture()
			heart.pixel_size=.022
			heart.shaded=false
			heart.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			heart.position.y=3.05
			node.add_child(heart)
	traffic[o.id]=node
	return node

func effect(event):
	if event=="impacto": shake=.48
	if event in ["salto","caída","impacto"]:
		var mat=Terrain.material(Color("ffad33") if event=="impacto" else Color("69e5ff"))
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		particles.mesh.material=mat
		particles.position=shadow.position+Vector3(0,.2,1.25)
		particles.restart()
		particles.emitting=true

func frame(dt,mode):
	time+=dt
	var s=drive.distance
	if road.material_override is ShaderMaterial:
		road.material_override.set_shader_parameter("night",rig.dark)
		road.material_override.set_shader_parameter("lane",drive.lane)
		road.material_override.set_shader_parameter("zcar",s)
	if s<chunk*4 or s>(chunk+14)*4:
		chunk=floori(s/4.0)
		pavement()
	var pos=point(drive.lane,.05,s)
	var exhibit=mode=="garage" and C.find(area,"garage")>=0
	if exhibit and not showroom:
		showroom=preload("res://runtime/showroom.gd").new()
		add_child(showroom)
		showroom.setup(rig.env)
	if showroom:
		showroom.visible=exhibit
		showroom.position=pos
		cam.environment=showroom.environment if exhibit else null
		road.visible=not exhibit
		if water: water.visible=not exhibit
		if rig.rain: rig.rain.visible=not exhibit
	if headlight: headlight.visible=not exhibit and rig.dark>.3
	hero.position=pos+Vector3.UP*drive.jump_y
	hero.rotation=Vector3(drive.vertical*.016,drive.angle(s)-drive.turn*.116,-drive.turn*.041)
	shadow.position=pos-Vector3.UP*.016
	shadow.rotation.y=hero.rotation.y
	hero.visible=mode!="play" or drive.immune<=0 or int(drive.immune*12)%3!=0
	stream_props(s,exhibit)
	for entry in props:
		var node=entry[0]
		var item=entry[1]
		var at=fposmod(-item.z-s+19,area.depth)+s-19+entry[2]*area.depth
		node.visible=not exhibit and at-s<minf(186,data.graphics.get("distance",186))
		if not node.visible: continue
		node.position=point(item.x-area.road_x,item.y,at)
		node.rotation.y=deg_to_rad(item.angle)+drive.angle(at)
	var active={}
	for o in drive.actors:
		active[o.id]=true
		var node=traffic[o.id] if traffic.has(o.id) else obstacle(o)
		node.visible=not exhibit
		node.position=point(o.x,.052,s+o.z)
		node.rotation.y=drive.angle(s+o.z)+(PI if o.kind=="car" else -PI*.5)
		if o.kind=="dog": node.position.y+=absf(sin(time*13))*.11
	for key in traffic.keys():
		if not key in active:
			traffic[key].queue_free()
			traffic.erase(key)
	if mode in ["menu","garage","settings","tracks","reset"]:
		var orbit=time*.22 if mode=="garage" else .71+sin(time*.34)*.19
		var r=9.5 if mode=="garage" else 8.75
		cam.h_offset=0
		cam.v_offset=0
		cam.fov=68
		cam.position=pos+Vector3(sin(orbit)*r,3.1,cos(orbit)*r)
		cam.look_at(pos+Vector3(0,-2.97 if mode=="garage" else -.78,0))
	else:
		cam.fov=preload("res://runtime/capsules.gd").read(area,"camera",79)+drive.speed*.1
		var back=point(drive.lane*.78,5.9,s-10.7)
		shake=maxf(0,shake-dt)
		cam.position=back+Vector3(sin(time*89),cos(time*63),0)*shake*.36
		cam.look_at(point(drive.lane*.48,1.2,s+10))
		cam.h_offset=data.touch.get("camera_x",.5)*-4+2
		cam.v_offset=(data.touch.get("camera_y",.65)-.65)*6

# Repeated, unmodified procedural models share one instanced draw per material.
# Imported rigs and custom PBR/tinted instances keep their own scene.
var batches={}
func batch(item):
	if item.tint or item.has("pbr") or not data.assets[item.asset].has("recipe"): return false
	if not item.asset in batches:
		var first=bank.fetch(data.assets[item.asset],folder)
		if not first: return false
		if bank.animator(first):
			first.free()
			return false
		var parts=[]
		for p in first.find_children("*","MeshInstance3D",true,false):
			var local=p.transform
			var parent=p.get_parent()
			while parent!=first:
				if parent is Node3D: local=parent.transform*local
				parent=parent.get_parent()
			var inst=MultiMeshInstance3D.new()
			inst.multimesh=MultiMesh.new()
			inst.multimesh.transform_format=MultiMesh.TRANSFORM_3D
			inst.multimesh.mesh=p.mesh
			add_child(inst)
			parts.append([inst.multimesh,first.transform*local])
		first.free()
		batches[item.asset]={"parts":parts,"items":[]}
	batches[item.asset].items.append(item)
	return true

func stream_props(s,exhibit):
	var limit=minf(data.graphics.distance,186)
	for group in batches.values():
		var count=0
		if not exhibit:
			for item in group.items:
				var at=fposmod(-item.z-s+19,area.depth)+s-19
				while at-s<limit:
					var basis=Basis(Vector3.UP,deg_to_rad(item.angle)+drive.angle(at)).scaled(Vector3.ONE*item.scale)
					var xform=Transform3D(basis,point(item.x-area.road_x,item.y,at))
					for part in group.parts: part[0].set_instance_transform(count,xform*part[1])
					count+=1
					at+=area.depth
		for part in group.parts: part[0].visible_instance_count=count
