extends TextureRect
# Inclination with a 3:4 slope. Each world row projects to one touch row.
const ROW_DEPTH = 1.25
var camera=Camera3D.new()
var facing=1.0
var view=SubViewport.new()
var pieces={}
var squares=[]
var mats={}
var sun=DirectionalLight3D.new()

func setup():
	mouse_filter=MOUSE_FILTER_IGNORE
	expand_mode=EXPAND_IGNORE_SIZE
	view.own_world_3d=true
	view.transparent_bg=true
	add_child(view)
	texture=view.get_texture()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=9
	view.add_child(camera)
	pose(Vector3.ZERO,0.0)
	sun.rotation_degrees=Vector3(-58,-32,0)
	view.add_child(sun)
	for i in 64:
		var block=BoxMesh.new()
		block.size=Vector3(1,.12,ROW_DEPTH)
		squares.append(part(view,block,point(i)-Vector3.UP*.06,"c99158"))

func point(i):
	return Vector3(i%8-3.5,0,(i/8-3.5)*ROW_DEPTH)

func material(hex):
	if not mats.has(hex):
		var m=StandardMaterial3D.new()
		m.albedo_color=Color(hex)
		m.roughness=.33
		mats[hex]=m
	return mats[hex]

func part(parent,mesh,pos,hex):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material(hex)
	parent.add_child(node)
	node.position=pos
	return node

func lathe(root,y,a,b,h,c):
	var mesh=CylinderMesh.new()
	mesh.radial_segments=16
	mesh.rings=1
	mesh.bottom_radius=a
	mesh.top_radius=b
	mesh.height=h
	return part(root,mesh,Vector3.UP*y,c)

func pose(focus:Vector3,weight:float):
	# Extra half-row above the board keeps crowns inside the viewport.
	var aim=Vector3(0,0,-.625*facing).lerp(focus,weight)
	var offset=Vector3(0,16-7*weight,12).rotated(Vector3.UP,weight*.52)
	offset.z*=facing
	offset.x*=facing
	camera.size=9.0-4.3*weight
	camera.position=aim+offset
	camera.look_at(aim)

func timber(root,pos,dims,color,angle=0.0):
	var block=BoxMesh.new()
	block.size=dims
	part(root,block,pos,color).rotation.z=angle

func carve(i,p):
	var root=Node3D.new()
	view.add_child(root)
	root.name="Piece"+str(i)
	root.set_meta("piece",p)
	root.position=point(i)
	var color="ffdfab" if p==p.to_upper() else "673a29"
	var k=p.to_lower()
	var h={"k":.84,"q":.73,"b":.64,"n":.56,"r":.49,"p":.39}[k]
	lathe(root,.07,.36,.31,.14,color)
	lathe(root,.15,.29,.24,.08,"d39748")
	lathe(root,.17+h*.5,.24,.12,h,color)
	lathe(root,h+.16,.19,.23,.08,color)
	if k=="p":
		var ball=SphereMesh.new()
		ball.radius=.19
		ball.height=.38
		ball.radial_segments=16
		ball.rings=8
		part(root,ball,Vector3.UP*.69,color)
	if k=="b":
		lathe(root,.91,.15,.23,.23,color)
		lathe(root,1.15,.23,.025,.27,color)
		timber(root,Vector3(.055,1.14,.13),Vector3(.045,.25,.1),"ffbf52",-.46)
	if k=="n":
		timber(root,Vector3(.055,.85,0),Vector3(.28,.48,.28),color,.3)
		timber(root,Vector3(-.1,1.06,0),Vector3(.49,.23,.29),color,.37)
		for z in [-.11,.11]:
			timber(root,Vector3(.045,1.23,z),Vector3(.095,.2,.07),color,-.28)
			timber(root,Vector3(-.12,1.1,z*1.36),Vector3.ONE*.065,"ffbd51")
	if k=="r":
		lathe(root,.53,.26,.28,.57,color)
		lathe(root,.82,.34,.34,.13,color)
		for j in 4:
			timber(root,Vector3.UP*.95+Vector3.RIGHT.rotated(Vector3.UP,j*PI/2)*.25,Vector3(.16,.16,.16),color)
	if k=="q":
		lathe(root,1.0,.18,.3,.24,color)
		for j in 7:
			var tooth=lathe(root,1.2,.085,.012,.26,"f3b54d")
			tooth.position+=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)*.24
	if k=="k":
		lathe(root,1.04,.26,.21,.15,color)
		timber(root,Vector3.UP*1.3,Vector3(.13,.49,.14),"ffbf52")
		timber(root,Vector3.UP*1.35,Vector3(.46,.13,.14),"ffbf52")
	return root

func sync(board,selected,targets,profile,reverse=false):
	facing=-1.0 if reverse else 1.0
	pose(Vector3.ZERO,0.0)
	view.size=Vector2i(8,9)*[0,480,720,1024][profile]/8
	view.msaa_3d=Viewport.MSAA_2X if profile==3 else Viewport.MSAA_DISABLED
	sun.shadow_enabled=profile>1
	for i in 64:
		var c="dcb180" if (i/8+i%8)%2==0 else "965937"
		squares[i].material_override=material("ffbf31" if i==selected else ("69ce8b" if i in targets else c))
		if pieces.has(i): pieces[i].show()
		if pieces.has(i) and pieces[i].get_meta("piece")!=board[i]:
			pieces[i].queue_free()
			pieces.erase(i)
		if board[i]!="" and not pieces.has(i): pieces[i]=carve(i,board[i])
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

func jump(src,dst,t,capture=-1):
	if not pieces.has(src): return
	var travel=smoothstep(0,.64 if capture>=0 else 1.0,t)
	pieces[src].position=point(src).lerp(point(dst),travel)+Vector3.UP*sin(travel*PI)*.64
	if capture>=0:
		var weight=smoothstep(0,.53,t)*(1.0-smoothstep(.66,1,t))
		pose(point(dst)+Vector3.UP*.56,weight)
		if pieces.has(capture): pieces[capture].visible=t<.63
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
