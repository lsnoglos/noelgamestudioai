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

const Civil=preload("res://runtime/civil.gd")
const Diner=preload("res://runtime/diner.gd")
var facades={}
var driver
var door
var bar
var flames
var boost_fx=0.0

func make_exhaust(car):
	var boosters=Node3D.new()
	car.add_child(boosters)
	boosters.visible=false
	for side in [-1,1]:
		for i in 2:
			var plume=MeshInstance3D.new()
			plume.mesh=CylinderMesh.new()
			plume.mesh.radial_segments=9
			plume.mesh.top_radius=.004
			plume.mesh.bottom_radius=.145 if i else .18
			plume.mesh.height=.7 if i else 1.32
			plume.rotation.x=PI*.5
			plume.position=Vector3(side*.63,.37,plume.mesh.height*.5)
			var mat=Terrain.material(Color("fff7ae" if i else "ff5922"))
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			if i==0:
				mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a=.72
			plume.material_override=mat
			boosters.add_child(plume)
	boosters.position.z=2.01
	return boosters

var opponents={}

func show_rivals(s):
	for view in opponents.values(): view[0].visible=false
	for r in drive.rivals:
		var ahead=r.at-s
		if ahead< -10 or ahead>165: continue
		if not opponents.has(r.slot):
			var car=model(drive.car.asset)
			car.scale=Vector3.ONE*drive.car.scale
			bank.appearance(car,drive.car,data.graphics,folder)
			var parts=[0,0,0,0,0,0,int(r.parts[0]),int(r.parts[1]),int(r.parts[2]),int(r.parts[3])]
			var color=Color(Drive.COLORS[parts[6]]) if parts[6] else Color(["ffa134","27bff1","ec4674","7fe270"][r.slot%4])
			finish_car(car,color,parts)
			var exhaust=make_exhaust(car)
			var label=Label3D.new()
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.modulate=Color("ffdf85")
			label.font_size=46
			label.outline_size=13
			label.position.y=2.42
			car.add_child(label)
			opponents[r.slot]=[car,exhaust,label]
		var entry=opponents[r.slot]
		entry[0].visible=true
		entry[0].position=point(r.lane,.05+r.jump,r.at)
		entry[0].rotation=Vector3(r.tilt*.016,drive.angle(r.at)-r.turn*.116,-r.turn*.041)
		entry[1].visible=r.boost
		entry[1].scale.z=1+.19*sin(time*65)
		entry[2].text=r.name+("   ·   P" if r.stop else "")
		entry[2].pixel_size=clampf((ahead+13)*.00054,.008,.043)

func buildings(s,exhibit):
	for place in drive.service.stops:
		var at=place.at
		var id=place.index
		if at-s>190 or at-s< -48:
			if facades.has(id):
				facades[id].queue_free()
				facades.erase(id)
			continue
		if not facades.has(id):
			var node=Diner.new()
			add_child(node)
			node.position=point(drive.service.side+11.85,.045,at)
			node.rotation.y=drive.angle(at)
			node.exterior(place)
			facades[id]=node
		facades[id].visible=not exhibit

func begin_visit():
	hero.visible=true
	flames.visible=false
	cam.h_offset=0
	cam.v_offset=0
	driver=Civil.new()
	add_child(driver)
	driver.build(3)
	# Additional hinged panel for cars with baked bodywork or no articulated doors.
	door=Node3D.new()
	hero.add_child(door)
	door.position=Vector3(.95,.74,-.72)
	for i in 3:
		var m=MeshInstance3D.new()
		m.mesh=BoxMesh.new()
		m.mesh.size=Vector3(.096,[.56,.35,.055][i],1.28)
		m.position=Vector3(0,[0,.454,.648][i],.64)
		var col=Color(Drive.COLORS[int(drive.wallet.parts[6])]) if drive.wallet.parts[6] else Color(drive.car.paint)
		var mat=Terrain.material([col,Color("263f56"),Color("b3bfc5")][i],.36)
		if i==1:
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a=.54
		m.material_override=mat
		door.add_child(m)
	visit_pose(0)

func visit_pose(t):
	var right=hero.basis.x.normalized()
	var back=hero.basis.z.normalized()
	var car=hero.position
	var front=facades[drive.service.active]
	var opening=smoothstep(0,.17,t)*(1-smoothstep(.30,.45,t))
	door.rotation.y=opening*1.24
	door.visible=opening>.005
	driver.visible=t>.115
	var rise=smoothstep(.115,.244,t)
	var foot=car+right*lerpf(.81,1.64,rise)+back*.41
	var dest=front.position
	var approach=dest-front.basis.x*1.12
	var walk=clampf((t-.295)/.63,0,1)
	var at=foot.lerp(approach,walk).lerp(dest+front.basis.x*.71,smoothstep(.925,1,t))
	driver.position=at
	driver.rotation.y=lerp_angle(hero.rotation.y-PI*.5,atan2(foot.x-approach.x,foot.z-approach.z),smoothstep(.25,.42,t))
	driver.rotation.y=lerp_angle(driver.rotation.y,front.rotation.y-PI*.5,smoothstep(.86,.96,t))
	driver.step((at-foot).length()*4.45+.34)
	driver.body.rotation.x=-.38*(1-rise)
	driver.body.position.y+=.035*rise
	var pan=smoothstep(.27,.70,t)
	var first=car+right*5.75+back*2.28+Vector3.UP*1.66
	var last=at-front.basis.x*6.45+front.basis.z*3.39+Vector3.UP*2.42
	cam.position=first.lerp(last,pan)+back*sin(PI*pan)*2.35
	cam.fov=75+9*pan
	cam.look_at(car.lerp(at,smoothstep(.08,.38,t))+Vector3.UP*(.88+.57*pan))

func inside():
	bar=Diner.new()
	add_child(bar)
	bar.position=Vector3(0,90,0)
	bar.interior(drive.service.stops[drive.service.active],rig.env)
	cam.environment=bar.environment
	if rig.rain: rig.rain.visible=false
	cam.position=bar.position+Vector3(0,2.36,6.47)
	cam.fov=79
	cam.look_at(bar.position+Vector3(0,-1.08,-1.1))

func end_visit():
	for node in [door,driver,bar]: node.queue_free()
	cam.environment=null
	if rig.rain: rig.rain.visible=true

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
	if "boost" in drive.service.enabled: flames=make_exhaust(hero)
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

func ribbon(st,s,t,x0,x1,y,color,kind=2.0,end0=null,end1=null):
	st.set_uv2(Vector2(kind,0))
	st.set_color(color)
	st.set_normal(Vector3.UP)
	var pts=[point(x0,y,s),point(x1,y,s),point(x1 if end1==null else end1,y,t),point(x0 if end0==null else end0,y,t)]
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
				var near=1.0-smoothstep(24,45,drive.service.gap(s+k))
				var far=1.0-smoothstep(24,45,drive.service.gap(s+k+1))
				ribbon(waves,s+k,s+k+1,width+3.5+near*24,180,-.015,Color.WHITE,2,width+3.5+far*24,180)
		elif theme_index==2:
			ribbon(st,s,t,width+4,180,-.01,Color("1899bd") if j%3 else Color("1a9cbb"))
			ribbon(st,s,t,width+3.5,width+4.4,.005,Color("b6f3f1"))
			ribbon(st,s,t,width+6,width+10,.005,Color("41cbbc"))
		ribbon(st,s,t,-width,width,0,Color("3b424e") if j%3 else Color("39404c"),1)
		for side in [-1,1]:
			var x=side*width
			var city=C.find(area,"city")>=0
			var offset=drive.service.extension(s) if side==1 else 0.0
			var next=drive.service.extension(t) if side==1 else 0.0
			var curb=x+offset
			var to=x+next
			if offset>0 or next>0:
				ribbon(st,s,t,width,curb,0,Color("434b54"),1,width,to)
				# Dashed separation at the entrance. Yellow rails identify the stopping zone.
				if j%2==0: ribbon(st,s,t,width-.12,width,.019,Color("fff3b4"))
				if drive.service.gap(s)<13:
					ribbon(st,s,t,width+.26,width+.39,.021,Color("ffd433"))
					if drive.service.gap(s)>9:
						ribbon(st,s,s+.25,width+.3,curb,.023,Color("ffd433"))
			if city or "walkers" in drive.service.enabled or offset or next:
				var reach=23.0 if offset or next else (6.4 if city else 2.6)
				ribbon(st,s,t,curb,curb+side*reach,.012,Color("888c9c"),3,to,to+side*reach)
				ribbon(st,s,t,curb+side*.48,curb+side*.59,.026,Color("35364a"),2,to+side*.48,to+side*.59)
				if city and posmod(j,12)==2 and drive.service.gap(s)>48:
					for k in 7:
						ribbon(st,s,t,side*(.2+k*.89),side*(.75+k*.89),.02,Color("d7dce6"))
			ribbon(st,s,t,curb,curb+side*.46,.016,Color("f5ede0") if j%2 else Color("e95c39"),2,to,to+side*.46)
			ribbon(st,s,t,curb-side*.41,curb-side*.29,.017,Color("ffde77"),2,to-side*.41,to-side*.29)
			if j%2==0: ribbon(st,s,t,side*1.94,side*2.08,.016,Color("fff8db"))
		if absf(s-drive.course.length)<2.1:
			for i in 24:
				for k in 2:
					var x=-width+i*width/12
					ribbon(st,s+k*.55,s+k*.55+.55,x,x+width/12,.026,Color.WHITE if (i+k)%2 else Color.BLACK)
	road.mesh=st.commit()
	if water: water.mesh=waves.commit()

func obstacle(o):
	if o.kind=="civil":
		var person=Civil.new()
		add_child(person)
		person.build(o.id)
		traffic[o.id]=person
		return person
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
		var col=Color("ffad33") if event=="impacto" else Color("69e5ff")
		var dust=event!="impacto" and "dust" in drive.service.enabled
		if dust:
			var wet=rig.rain!=null or C.read(area,"wet",0)>.2
			col=Color("bee7ff") if wet else Color(["b7b2a8","c19a67","f7d6a6","978882"][theme_index])
			particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
			particles.emission_box_extents=Vector3(.86,.025,1.6)
			particles.initial_velocity_max=4 if event=="salto" else 6
			particles.amount=roundi((36 if event=="salto" else 52)*drive.service.enabled.dust)
			particles.color_ramp=Gradient.new()
			particles.color_ramp.colors=PackedColorArray([Color(1,1,1,.76),Color(1,1,1,0)])
		else:
			particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_POINT
			particles.initial_velocity_max=8
			particles.amount=32
			particles.color_ramp=null
		var mat=Terrain.material(col)
		if dust:
			mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.vertex_color_use_as_albedo=true
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		particles.mesh.material=mat
		particles.position=point(drive.lane,.16,drive.distance)+Vector3(0,0,.15 if dust else 1.25)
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
	show_rivals(s)
	buildings(s,exhibit)
	if flames:
		flames.visible=mode=="play" and drive.service.boost_left>0
		flames.scale.z=1+.19*sin(time*65)
		boost_fx=move_toward(boost_fx,1 if flames.visible else 0,dt*3.5)
	stream_props(s,exhibit)
	for entry in props:
		var node=entry[0]
		var item=entry[1]
		var at=fposmod(-item.z-s+19,area.depth)+s-19+entry[2]*area.depth
		node.visible=not exhibit and not drive.service.reserved(item.x-area.road_x,at,18) and at-s<minf(186,data.graphics.get("distance",186))
		if not node.visible: continue
		node.position=point(item.x-area.road_x,item.y,at)
		node.rotation.y=deg_to_rad(item.angle)+drive.angle(at)
	var active={}
	for o in drive.actors+drive.civilians:
		active[o.id]=true
		var node=traffic[o.id] if traffic.has(o.id) else obstacle(o)
		node.visible=not exhibit and (o.kind!="civil" or o.z<120 or o.cross!=0)
		if not node.visible: continue
		node.position=point(o.x,.052,s+o.z)
		node.rotation.y=drive.angle(s+o.z)+(PI if o.kind=="car" else -PI*.5)
		if o.kind=="civil":
			node.rotation.y=-PI*.5*o.cross if o.cross else drive.angle(s+o.z)+(PI if o.direction<0 else 0)
			node.step(o.walk)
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
		cam.fov=preload("res://runtime/capsules.gd").read(area,"camera",79)+drive.speed*.1+boost_fx*9.0
		var back=point(drive.lane*.78,5.9,s-10.7-boost_fx*1.15)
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
					if drive.service.reserved(item.x-area.road_x,at,18):
						at+=area.depth
						continue
					var basis=Basis(Vector3.UP,deg_to_rad(item.angle)+drive.angle(at)).scaled(Vector3.ONE*item.scale)
					var xform=Transform3D(basis,point(item.x-area.road_x,item.y,at))
					for part in group.parts: part[0].set_instance_transform(count,xform*part[1])
					count+=1
					at+=area.depth
		for part in group.parts: part[0].visible_instance_count=count
