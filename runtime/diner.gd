extends "res://runtime/showroom.gd"
## Two camera sets expressed in metres. The doorway is at local (0,0,0).
var wood=surface("86452c",.05,.58)
var slat=surface("b76c42",.08,.51)
var trim=surface("163244",.26,.51)
var chrome=surface("b0c3c9",.81,.22)
var lamp=surface("ffc779",.24,.26,1.55)
var line=surface("63ffe5",.22,.22,1.7)
var glow=surface("ff9943",.05,.3,.55)
var seat=surface("ba4531",.03,.52)
var panel=surface("124953",.07,.6)
var brass=surface("da9b49",.57,.24)
var accent

func box(size,at,mat):
	var b=BoxMesh.new()
	b.size=size
	return piece(b,mat,at)

func cylinder(w,h,at,mat,ratio=1.0):
	var m=CylinderMesh.new()
	m.radial_segments=12
	m.height=h
	m.bottom_radius=w
	m.top_radius=w*ratio
	return piece(m,mat,at)

func sign_text(text,at,scale_m,color,angle=0.0):
	var label=Label3D.new()
	label.text=text
	label.position=at
	label.rotation.y=angle
	label.modulate=Color(color)
	label.font_size=80
	label.outline_size=9
	label.pixel_size=scale_m/80
	label.shaded=false
	add_child(label)

func spot(at,size,energy,color="ffcb92"):
	var light=OmniLight3D.new()
	light.position=at
	light.light_energy=energy
	light.omni_range=size
	light.light_color=Color(color)
	add_child(light)

func exterior(stop):
	accent=surface(["156570","a53228","2f436b","425d42","913b29","174755"][stop.style])
	# Solid structural wings around an open entrance, with a lit recess behind.
	box(Vector3(10,.35,17),Vector3(4,-.13,0),trim)
	box(Vector3(7,4,16),Vector3(5.5,2,0),wood)
	box(Vector3(2.12,2.9,2.2),Vector3(2.86,1.45,0),glow)
	for side in [-1,1]:
		box(Vector3(2,4,6.9),Vector3(1,2,side*4.55),wood)
		box(Vector3(.16,1.85,5.85),Vector3(-.1,1.87,side*4.55),glow)
		for k in 6:
			box(Vector3(.25,2, .085),Vector3(-.22,1.87,side*(1.59+k*1.18)),trim)
		box(Vector3(.26,.09,6),Vector3(-.23,2.36,side*4.55),trim)
		box(Vector3(.43,.13,6.04),Vector3(-.25,.925,side*4.55),brass)
		for k in 4:
			box(Vector3(.25,.053,6.8),Vector3(-.132,.14+k*.174,side*4.55),slat)
		box(Vector3(.31,3,.235),Vector3(-.13,1.5,side*1.04),trim)
		box(Vector3(.34,2.9,.044),Vector3(-.14,1.45,side*1.04),line)
		box(Vector3(.3,3.7,.34),Vector3(-1.5,1.85,side*7.63),chrome)
		box(Vector3(.27,4.1,.27),Vector3(1.48,2.05,side*8.05),brass)
		box(Vector3(7.22,1.86,.1),Vector3(5.2,1.85,side*8.04),glow)
		for i in 7:
			box(Vector3(.1,2,.17),Vector3(1.61+i*1.19,1.85,side*8.10),trim)
	box(Vector3(11.3,.74,16.8),Vector3(3.6,3.66,0),accent)
	for y in [3.27,4.05]:
		box(Vector3(11.43,.075,16.96),Vector3(3.6,y,0),line if y>4 else lamp)
	box(Vector3(1.8,1.02,2.45),Vector3(.79,3.16,0),wood)
	sign_text(stop.name.to_upper(),Vector3(-2.09,3.65,0),.54,"ffe7a1",-PI*.5)
	sign_text("ENTRADA",Vector3(-.18,2.92,0),.32,"fff5dc",-PI*.5)
	# Projecting sign reads from the road even when the facade is almost edge-on.
	var p=Vector3(-2.96,4.48,9.35)
	cylinder(.155,4.5,Vector3(p.x,2.25,p.z),chrome)
	box(Vector3(7.6,2.72,.32),p,trim)
	box(Vector3(7.32,2.43,.34),p,accent)
	box(Vector3(7.1,.078,.4),p+Vector3.UP*1.22,lamp)
	sign_text(stop.name,p+Vector3(0,.54,.2),.68,"ffffff")
	sign_text("¡Llénate de energía aquí!",p+Vector3(0,-.15,.2),.47,"ffe177")
	sign_text("P    •    DERECHA",p+Vector3(0,-.84,.2),.44,"84ffeb")
	spot(Vector3(-2,2.72,0),6,5.2)

func interior(stop,source):
	environment=source.duplicate()
	environment.fog_enabled=false
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy=.43
	environment.ambient_light_color=Color("fadaac")
	box(Vector3(13,.16,13),Vector3(0,-.09,1),wood)
	box(Vector3(13,.24,13),Vector3(0,4.56,1),trim)
	box(Vector3(13,5,.17),Vector3(0,2.4,-3.64),panel)
	for i in 31:
		box(Vector3(.052,4.48,.14),Vector3(-6+i*.4,2.24,-3.52),wood)
	for side in [-1,1]:
		box(Vector3(.13,5,12),Vector3(5.62*side,2.4,1),wood)
		for y in [1.45,2.14,2.83]:
			box(Vector3(2.3,.108,.49),Vector3(3.1*side,y,-3.2),slat)
			box(Vector3(2.3,.035,.042),Vector3(3.1*side,y-.065,-2.98),lamp)
			for i in 7:
				var x=side*(2.2+i*.29)
				var mat=[brass,seat,panel,chrome][(i+int(y*7))%4]
				var h=.25+(i%3)*.056
				cylinder(.095,h,Vector3(x,y+h*.5+.063,-3.21),mat,.87)
				cylinder(.044,.12,Vector3(x,y+h+.12,-3.21),mat)
	box(Vector3(3.9,1.38,.23),Vector3(0,2.53,-3.32),brass)
	box(Vector3(3.8,1.28,.24),Vector3(0,2.53,-3.3),trim)
	sign_text(stop.name.to_upper(),Vector3(0,2.72,-3.16),.33,"ffde99")
	sign_text("CAFÉ   •   COCINA   •   BAR",Vector3(0,2.24,-3.16),.17,"96f7e0")
	box(Vector3(10,1.14,1.12),Vector3(0,.57,-.48),wood)
	for i in 38:
		box(Vector3(.18,1.1,.06),Vector3(-4.8+i*.26,.57,.096),slat)
	box(Vector3(10.3,.16,1.44),Vector3(0,1.19,-.46),trim)
	box(Vector3(10.29,.035,.05),Vector3(0,1.1,.23),lamp)
	for k in range(-3,4):
		var x=k*1.28
		cylinder(.36,.09,Vector3(x,.055,.89),trim)
		cylinder(.065,.71,Vector3(x,.42,.89),chrome)
		cylinder(.33,.077,Vector3(x,.72,.89),brass)
		cylinder(.36,.149,Vector3(x,.832,.89),seat)
		cylinder(.106,.23,Vector3(x+.34,1.39,-.41),brass)
	for x in [-3.25,-1.72,1.72,3.25]:
		cylinder(.014,1.6,Vector3(x,3.92,-.3),trim)
		cylinder(.34,.31,Vector3(x,3.21,-.3),brass,.33)
		cylinder(.268,.095,Vector3(x,3.042,-.3),lamp)
		spot(Vector3(x,2.76,-.3),4,2.6)
	spot(Vector3(0,2.81,-2.33),5,2.1,"88edff")
