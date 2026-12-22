extends TextureRect
const ROW_DEPTH = 1.0307764064 # Compensate for the orthographic camera tilt (sqrt(17)/4).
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
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=8
	view.add_child(camera)
	camera.position=Vector3(0,16,4)
	camera.look_at(Vector3.ZERO)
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

func carve(i,p):
	var root=Node3D.new()
	view.add_child(root)
	root.name="Piece"+str(i)
	root.set_meta("piece",p)
	root.position=point(i)
	var color="ffdfab" if p==p.to_upper() else "49251d"
	var k=p.to_lower()
	var h={"k":.84,"q":.73,"b":.64,"n":.56,"r":.49,"p":.39}[k]
	lathe(root,.07,.36,.31,.14,color)
	lathe(root,.15,.29,.24,.08,"d39748")
	lathe(root,.17+h*.5,.24,.12,h,color)
	lathe(root,h+.16,.19,.23,.08,color)
	if k in ["p","b","n"]:
		var ball=SphereMesh.new()
		ball.radius=.19
		ball.height=.55 if k=="b" else .38
		ball.radial_segments=16
		ball.rings=8
		part(root,ball,Vector3.UP*(h+.36),color)
	if k=="n":
		var nose=BoxMesh.new()
		nose.size=Vector3(.36,.21,.24)
		part(root,nose,Vector3(-.16,h+.35,0),color).rotation.z=.3
		lathe(root,h+.58,.12,0,.23,color)
	if k in ["r","q"]:
		lathe(root,h+.26,.21,.3,.17,color)
		for j in 6:
			var tooth=lathe(root,h+.4,.075,.075 if k=="r" else 0,.17,color)
			tooth.position+=Vector3.RIGHT.rotated(Vector3.UP,j*PI/3)*.23
	if k=="k":
		for dims in [Vector3(.12,.45,.12),Vector3(.4,.12,.12)]:
			var cross=BoxMesh.new()
			cross.size=dims
			part(root,cross,Vector3.UP*(h+.4),color)
	return root

func sync(board,selected,targets,profile):
	view.size=Vector2i.ONE*[0,480,720,1024][profile]
	view.msaa_3d=Viewport.MSAA_2X if profile==3 else Viewport.MSAA_DISABLED
	sun.shadow_enabled=profile>1
	for i in 64:
		var c="dcb180" if (i/8+i%8)%2==0 else "965937"
		squares[i].material_override=material("ffbf31" if i==selected else ("69ce8b" if i in targets else c))
		if pieces.has(i) and pieces[i].get_meta("piece")!=board[i]:
			pieces[i].queue_free()
			pieces.erase(i)
		if board[i]!="" and not pieces.has(i): pieces[i]=carve(i,board[i])
	view.render_target_update_mode=SubViewport.UPDATE_ONCE

func jump(src,dst,t):
	if pieces.has(src):
		pieces[src].position=point(src).lerp(point(dst),t)+Vector3.UP*sin(t*PI)*.8
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
