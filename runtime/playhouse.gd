extends Control
## Logical stage shared by direct manipulation and gameplay.
const T=preload("res://runtime/tableau.gd")
const S=preload("res://runtime/lantern_session.gd")
const GOLD=Color("ffd589")
const ICE=Color("7dffe8")
const DARK=Color("091620")
const INK=Color("f5f2e6")
const BOXES=[[15,2,400,370],[433,22,395,351],[835,4,404,370],[72,379,285,462],[383,380,492,462],[967,381,174,462],[6,965,438,210],[449,869,423,326],[906,849,292,363]]
const JOINTS=[[10,306],[320,619],[630,935],[944,1246]]
const TILES=[[5,310],[360,608],[694,852],[988,1193]]
static var art=[]
static var halo
var session=S.new()
var editing=false
var selected=-1
var origin=0.0
var mag=1.0
var clock=0.0
var zoom=1.0
var focus=550.0
var drag=-1
var start
var drawings=preload("res://runtime/sprites.gd").new()
var held={}
var hover_pose=0
var sound
var exit_fn
signal picked(index)
signal moved(index,x,y)

static func load_art():
	if art: return
	for key in T.ART:
		var file="res://assets/"+key+".webp"
		if FileAccess.file_exists(file+".bytes"): file+=".bytes"
		var im=Image.new()
		if im.load_webp_from_buffer(FileAccess.get_file_as_bytes(file))!=OK: push_error(file)
		im.generate_mipmaps()
		art.append(ImageTexture.create_from_image(im))
	var glow=Image.create(96,96,false,Image.FORMAT_RGBA8)
	for y in 96:
		for x in 96:
			var f=maxf(0,1-Vector2(x-48,y-48).length()/48)
			glow.set_pixel(x,y,Color(1,1,1,f*f))
	halo=ImageTexture.create_from_image(glow)

func setup(d,index=0,edit=false,folder="res://"):
	drawings.root=folder
	drawings.entries=d.assets
	load_art()
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	editing=edit
	session.begin(d,index)
	if not edit:
		sound=preload("res://runtime/audio.gd").new()
		add_child(sound)
		sound.project=d
		sound.music("ambiente")
		session.cue.connect(func(key): sound.play(key))
		session.changed.connect(checkpoint)
		if not exit_fn and FileAccess.file_exists(save_name()):
			var value=int(FileAccess.get_file_as_string(save_name()))
			if value>0 and value<d.levels.size(): session.load_stage(value)
	queue_redraw()

func save_name():
	return "user://chapter_"+session.doc.id+".txt"

func checkpoint(i):
	if exit_fn: return
	var file=FileAccess.open(save_name(),FileAccess.WRITE)
	if file: file.store_string(str(i))

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		held.clear()
		if session.mode=="fight": session.mode="pause"

func _process(dt):
	if not session.doc: return
	clock+=dt
	if not editing:
		var keys=held.values()
		var left=KEY_A in keys or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
		var right=KEY_D in keys or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
		session.tick(minf(dt,.06),int(right)-int(left),KEY_J in keys or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_SPACE))
		focus=lerpf(focus,session.hero.x+140,1-exp(-dt*6))
	queue_redraw()

func lens():
	mag=minf(size.y/620.0,size.x/1100.0)*zoom
	if mag<=0: mag=1
	origin=clampf(focus-550/zoom,0,maxf(0,T.W-1100/zoom))

func offset():
	return (size-Vector2(1100,620)*mag/zoom)*.5+Vector2(0,(1-zoom)*492*mag/zoom)

func local_at(p):
	return (p-offset())/mag+Vector2(origin,0)

func hit(pos):
	var cast=session.scene.cast
	for layer in [1,0]:
		for i in range(cast.size()-1,-1,-1):
			var o=cast[i]
			if int(o.type<=4 or o.type>=10)!=layer: continue
			var dim=T.dimensions(o)
			if Rect2(Vector2(o.x-dim.x*.5,o.y-dim.y),dim).has_point(pos): return i
	return -1

func _gui_input(e):
	if not session.doc: return
	if not editing:
		var idx=-1
		if e is InputEventMouseButton and e.device==InputEvent.DEVICE_ID_EMULATION: return
		if e is InputEventScreenTouch or e is InputEventScreenDrag: idx=e.index
		elif not e is InputEventMouseButton: return
		accept_event()
		if not e is InputEventScreenDrag and not e.pressed:
			held.erase(idx)
			return
		var at=(e.position-offset())/mag
		if e is InputEventScreenDrag:
			if held.get(idx) in [KEY_A,KEY_D]: held[idx]=KEY_A if at.x<123 else KEY_D
			return
		if exit_fn and at.x>1000 and at.y<73:
			exit_fn.call()
			return
		if session.mode in ["fight","pause"] and at.x>926 and at.y<73: session.press(KEY_P)
		elif session.mode!="fight":
			session.press(KEY_ENTER)
			if session.mode=="fight": print("Tableau | partida")
		else:
			var key=KEY_A if at.x<123 else (KEY_D if at.x<275 else (KEY_K if at.x<880 else (KEY_W if at.x<980 else KEY_J)))
			held[idx]=key
			if key==KEY_D: print("Tableau | avanzar")
			if key==KEY_J: print("Tableau | disparar")
			session.press(key)
		return
	if e is InputEventMouseButton:
		var p=local_at(e.position)
		if e.button_index in [4,5] and e.pressed:
			zoom=clampf(zoom*(1.15 if e.button_index==4 else 1/1.15),.4,2.5)
			focus=clampf(p.x-(e.position.x-size.x*.5)/(zoom*minf(size.y/620,size.x/1100)),550/zoom,T.W-550/zoom)
			lens()
			return
		if e.pressed:
			drag=hit(p) if e.button_index==1 else -1
			if drag<0: drag=-2
			else:
				var o=session.scene.cast[drag]
				start=p-Vector2(o.x,o.y)
				selected=drag
				picked.emit(drag)
		else:
			if drag>=0:
				var o=session.scene.cast[drag]
				moved.emit(drag,o.x,o.y)
			drag=-1
	elif e is InputEventMouseMotion:
		if drag==-2: focus=clampf(focus-e.relative.x/mag,550/zoom,T.W-550/zoom)
		elif drag>=0:
			var p=local_at(e.position)-start
			var o=session.scene.cast[drag]
			o.x=clampf(p.x,45,T.W-45)
			o.y=clampf(p.y,410,600)

func _input(e):
	if editing or not session.doc or not is_visible_in_tree(): return
	if e is InputEventKey and e.pressed and not e.echo:
		if exit_fn and e.keycode in [KEY_ESCAPE,KEY_F5]: exit_fn.call()
		else: session.press(e.keycode)
		get_viewport().set_input_as_handled()

func reset():
	draw_set_transform(offset()-Vector2(origin*mag,0),0,Vector2.ONE*mag)

func light(at,r,c):
	draw_texture_rect(halo,Rect2(at-Vector2.ONE*r,Vector2.ONE*r*2),false,c)

func prop(id,x,y,w,h,tint=Color.WHITE):
	var b=BOXES[id]
	draw_texture_rect_region(art[3],Rect2(x-w*.5,y-h,w,h),Rect2(b[0],b[1],b[2],b[3]),tint)

func structure(o):
	var k=int(o.type)
	var c=Color(T.COLOURS[o.color])
	draw_set_transform(offset()+(Vector2(o.x-origin,o.y))*mag,0,Vector2.ONE*mag*o.scale)
	match k:
		5:
			for j in int(o.modules):
				prop([0,1,2,1][j],(j-(o.modules-1)*.5)*154,0,170,161,c)
		6:
			prop(4,0,0,180,171,c)
			for j in mini(2,o.modules):
				prop(3,-100 if j==0 else 100,0,95,238,c)
		7:
			prop(5,0,0,78,237,c)
			light(Vector2(0,-193),80,Color(1,.64,.24,.58+.12*sin(clock*4)))
		8: prop(6,0,0,240,110,c)
		9: prop(7,0,0,178,118,c)
		10,11,12:
			var y=-4*sin(clock*3)
			light(Vector2(0,-32),75,Color(.1,1,.75,.5))
			if k==10:
				draw_rect(Rect2(-22,y-32,44,32),DARK)
				draw_rect(Rect2(-22,y-32,44,32),ICE,false,2)
				draw_line(Vector2(-10,y-16),Vector2(10,y-16),ICE,5)
				draw_line(Vector2(0,y-26),Vector2(0,y-6),ICE,5)
			else: prop(8,0,y,35 if k==11 else 95,51 if k==11 else 127,c)
	reset()

# Joint space is local to the hip. Split sleeves and trousers at elbows and knees.
func limb(skin,id,at,w,h,bend,tint,u=0.0,v=1.0):
	if skin is String:
		var custom=drawings.texture(drawings.entries[skin])
		if custom:
			draw_set_transform_matrix(draw_base*Transform2D(bend,at))
			var region=Rect2(0,custom.get_height()*u,custom.get_width(),custom.get_height()*(v-u))
			draw_texture_rect_region(custom,Rect2(-w*.47,-3,w,h+5),region,tint)
			return
		skin=0
	var tile=TILES[id]
	var row=JOINTS[skin]
	var src=Rect2(tile[0],lerpf(row[0],row[1],u),tile[1]-tile[0],(row[1]-row[0])*(v-u))
	if id==2 and skin!=3: src.position.x=722; src.size.x=121
	if id==3 and skin!=3: src.position.x=1016; src.size.x=144
	var xf=draw_base*Transform2D(bend,at)
	draw_set_transform_matrix(xf)
	draw_texture_rect_region(art[2],Rect2(-w*.47,-3,w,h+5),src,tint)
var draw_base

func actor(o):
	var k=int(o.type)
	var enemy=k!=0
	var large=k==4
	var r=o.parts
	var walk=o.get("walk",0.0)
	var live=selected>=0 and editing and session.scene.cast[selected]==o
	if live and hover_pose==1: walk=clock*10
	var stride=sin(walk) if walk else 0.0
	var jump=o.get("jump",0.0)
	var fire=o.get("strike",0)>0 or (live and hover_pose==2)
	var dir=o.get("dir",-1 if enemy else 1)
	var x=o.x-origin
	var y=o.y-jump
	var a=T.dimensions(o).y/150.0
	var c=Color(T.COLOURS[o.color])
	if o.get("flash",0)>0: c=Color(2,1.35,.8)
	var shadow=c.darkened(.38)
	var hip=Vector2(x,y+absf(stride)*3-68*a)
	draw_base=Transform2D(0,Vector2(dir,1)*mag*a,0,offset()+hip*mag)
	for side in [-1,1]:
		var angle=stride*side*.59 if jump<=0 else side*.62
		var knee=maxf(0,-cos(walk)*side)*.69 if walk else 0.0
		if jump>0: knee=.68
		var joint=Vector2(-2*side,-2)
		var col=shadow if side<0 else c
		var w=39 if large else 31
		limb(r[3],3,joint,w,35,-angle,col,0,.49)
		limb(r[3],3,joint+Vector2(0,34).rotated(-angle),w,34,-angle+knee,col,.46,1)
	var lean=8 if enemy else 3
	var shoulder=Vector2(lean,-42+sin(clock*3)*.9)
	for side in [-1,1]:
		if side==1:
			limb(r[1],1,Vector2(lean*.5,-51),54 if large else 43,53,.12 if enemy else .05,c)
			limb(r[0],0,shoulder+Vector2(8 if enemy else 0,-37),48 if large or (not r[0] is String and r[0]==2) else 40,38,.15 if enemy else -.04,c)
		var up=-1.1+side*.22 if enemy else (-1.05 if side==-1 else -.48)
		if fire: up=-1.52 if enemy else -.82
		var arm=shoulder+Vector2(-5*side,0)
		var col=shadow if side<0 else c
		var w=34 if large else 21
		limb(r[2],2,arm,w,27,up,col,0,.47)
		limb(r[2],2,arm+Vector2(0,24).rotated(up),w,30,up-.27 if enemy else -1.83,col,.44,1)
	if not enemy:
		draw_set_transform_matrix(draw_base)
		var gun=Vector2(31 if fire else 36,-34)
		draw_rect(Rect2(gun,Vector2(46,13)),DARK)
		draw_rect(Rect2(gun+Vector2(4,2),Vector2(35,5)),Color("68767a"))
		draw_line(gun+Vector2(9,6),gun+Vector2(45,6),ICE,3)
		if fire: light(gun+Vector2(48,6),31,ICE)
	reset()
	if enemy and not editing:
		var dim=T.dimensions(o)
		var b=Vector2(o.x-26,y-dim.y-12)
		draw_rect(Rect2(b,Vector2(52,5)),DARK)
		draw_rect(Rect2(b,Vector2(52*o.life/o.hp,4)),GOLD if large else Color("ff6251"))

func _draw():
	if not session.doc: return
	lens()
	var s=session.scene
	draw_rect(Rect2(Vector2.ZERO,size),DARK)
	var sky=int(s.sky)
	var tex=art[int(sky/3)]
	var src=Rect2(0,(sky%3)*418+3,1254,411)
	var bw=1640.0
	var ox=origin*(bw-1100)/(T.W-1100) if not editing else (focus-550)*(bw-1100)/(T.W-1100)
	if editing: ox=origin-(focus-550)*(1.0-(bw-1100)/(T.W-1100))
	var bx=origin-ox
	var base=offset()
	draw_set_transform(base-Vector2(origin*mag,0),0,Vector2.ONE*mag)
	var dest=Rect2(bx,0,bw,540)
	draw_texture_rect_region(tex,dest,src)
	for j in [-1,1]:
		var at=dest
		at.position.x+=bw*j
		if at.end.x>=origin and at.position.x<origin+1100/zoom: draw_texture_rect_region(tex,at,src)
	for i in 32:
		var at=Rect2(bx+sin(i*8+clock*2)*4,539+i*3,bw,3.1)
		draw_texture_rect_region(tex,at,Rect2(0,src.end.y-i*2-4,1254,3),Color(.42,.5,.58))
	draw_rect(Rect2(0,486,T.W,150),Color(.03,.065,.11,.32))
	for i in 38:
		var x=fposmod(i*281+14*sin(i+clock),T.W)
		draw_line(Vector2(x,534+i*2),Vector2(x+20+i%7*7,534+i*2),Color(.97,.85,.6,.13),1.3)
	var actors=[]
	for o in s.cast:
		if o.x<origin-410 or o.x>origin+1100/zoom+410: continue
		if o.type>4: structure(o)
		else: actors.append(o)
	for o in actors:
		light(Vector2(o.x,o.y),53*o.scale,Color(0,0,0,.6))
		draw_line(Vector2(o.x-39,o.y),Vector2(o.x+39,o.y),Color(0,0,0,.53),5)
		actor(o)
	for b in session.bolt:
		var col=[Color("c3ff58"),ICE,Color("b7adff")][b.kind]
		var pos=Vector2(b.x,b.y)
		draw_line(pos,pos-Vector2(b.speed*.055,0),col,5)
		light(pos,38,col)
		draw_circle(pos,6,INK)
	for e in session.effects:
		var c=ICE if s.cure or e.kind==2 else GOLD
		c.a=1-e.age/.42
		var pos=Vector2(e.x,e.y)
		draw_arc(pos,4+e.age*174,0,TAU,32,c,3)
		for j in 14:
			var ray=Vector2.from_angle(j*2.4+e.age)
			var p=pos+ray*e.age*(120+j*10)
			draw_line(p,p+ray*12,c,2)
			if e.kind==2:
				draw_line(pos,p+ray.orthogonal()*9,c,1.3)
				draw_line(p+ray.orthogonal()*9,p+ray*17,c,1.5)
	if editing and selected>=0 and selected<s.cast.size():
		var o=s.cast[selected]
		var dim=T.dimensions(o)
		var rect=Rect2(Vector2(o.x-dim.x*.5,o.y-dim.y),dim).grow(7)
		draw_rect(rect,Color(.25,1,.81,.08))
		draw_rect(rect,ICE,false,2.2/mag)
		for p in [rect.position,rect.end,Vector2(rect.position.x,rect.end.y),Vector2(rect.end.x,rect.position.y)]: draw_circle(p,4/mag,ICE)
	# Front foliage travels faster than the street.
	for j in range(-1,6):
		prop(7,75+j*730-origin*.34,740,360,189,Color(.21,.26,.35))
	for j in 85:
		var rain=sky in [2,3]
		var x=origin+fposmod(j*331+clock*(19+j%11)-origin*1.29,1100/zoom)
		var y=fposmod(j*183+clock*(579 if rain else -19-j%17),620)
		var pos=Vector2(x,y)
		if rain: draw_line(pos,pos+Vector2(-5,22),Color(.78,.92,1,.35),1.15)
		else:
			var color=Color(1,.62,.21,.83) if sky!=5 else Color(1,.7,.77,.9)
			draw_circle(pos,1+j%3*.7,color)
			if j%4==0: light(pos,9,color)
	draw_set_transform(offset(),0,Vector2.ONE*mag/zoom)
	if not editing: hud()

func label(txt,x,y,px=18,c=INK,w=-1,center=false):
	var p=Vector2(x,y)
	var align=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	var f=ThemeDB.fallback_font
	draw_string_outline(f,p,txt,align,w,px,4,Color(.02,.04,.07,.65))
	draw_string(f,p,txt,align,w,px,c)

func panel(x,y,w,h,color=Color(.02,.065,.1,.87)):
	draw_rect(Rect2(x,y,w,h),color)

func hud():
	var h=session.hero
	var title=session.doc.levels[session.level].name
	var m=session.mode
	if m=="end":
		for n in 60:
			var pos=Vector2(fposmod(n*111+sin(clock+n)*63,1100),fposmod(620+n*83-clock*(41+n),620))
			light(pos,15,Color(.48,1,.9,.82))
			draw_circle(pos,2,ICE)
	if m not in ["fight","pause"]:
		panel(0,0,1100,620,Color(.01,.025,.055,.18))
		panel(0,382,1100,238)
		panel(54,416,49,3,GOLD)
		var headings={"intro":title,"lost":"Vuelve a levantarte","won":"Sector a salvo","end":"León vuelve a respirar" if session.scene.cure else "Misión cumplida"}
		var chapter="%02d   /   %02d"%[session.level+1,session.doc.levels.size()]
		label(session.doc.name.to_upper()+"     •     "+chapter,116,424,16,GOLD)
		label(headings[m],51,479,44,INK,990)
		var msg=session.scene.intro
		if m=="lost": msg="La ciudad aún te necesita. Volvé a intentarlo desde este sector."
		if m=="won": msg="Siguiente parada   ·   "+session.doc.levels[session.level+1].name
		if m=="end": msg=session.doc.get("closing","Aventura completada   ·   "+session.doc.author)
		draw_multiline_string(ThemeDB.fallback_font,Vector2(55,514),msg,HORIZONTAL_ALIGNMENT_LEFT,950,20,2,INK)
		label("TOCA PARA CONTINUAR    /    ENTER" if m!="end" else "VOLVER A JUGAR    /    ENTER",55,593,16,ICE)
		if m=="intro" and session.level==0: label("A D   Mover     W   Saltar     J   Plasma     K   Arco",565,593,16,INK)
	else:
		panel(21,18,260,75)
		label("VIDA    %02d"%h.life,35,44,16)
		panel(136,32,126*h.life/h.hp,12,ICE)
		label("CARGA",35,77,16,GOLD)
		for i in 10: panel(136+i*13,64,9,12,GOLD if i<session.ammo else Color("485465"))
		panel(300,18,511,75)
		label("%02d   /   "%(session.level+1)+title.to_upper()+"     ·     "+str(session.count)+" pendientes",316,44,17,GOLD,480)
		label(session.scene.goal,316,75,17,INK,478)
		label("◀" if session.exit.x<h.x else "▶",834,54,24,ICE)
		label(str(roundi(absf(session.exit.x-h.x)/10))+" m",865,53,16)
		for b in [[73,"A","Atrás"],[174,"D","Avanza"],[825,"K","Arco"],[929,"W","Salta"],[1032,"J","Cura" if session.scene.cure else "Plasma"]]:
			draw_circle(Vector2(b[0],564),43,Color(.025,.06,.1,.72))
			draw_arc(Vector2(b[0],564),42,0,TAU,40,ICE,1.7)
			label(b[1],b[0]-42,563,21,INK,84,true)
			label(b[2],b[0]-42,584,14,ICE,84,true)
		if session.grab>0:
			panel(298,258,504,96)
			label("¡SOLTATE!   ·   Pulsa en orden",298,290,20,GOLD,504,true)
			for i in 3: label(["A","D","J"][i],463+i*79,333,31,ICE if session.index>i else INK)
			panel(298,350,504*session.grab/2.6,4,GOLD)
		elif session.duration>0:
			panel(360,545,380,40)
			label(session.notice,360,572,18,ICE,380,true)
		if m=="pause":
			panel(0,0,1100,620,Color(.02,.06,.09,.65))
			label("Pausa   ·   Toca para volver",0,325,32,INK,1100,true)
	if m in ["fight","pause"]:
		panel(936,18,60,49)
		label("II",936,51,22,ICE,60,true)
	if exit_fn:
		panel(1005,18,81,49)
		label("Editar",1005,49,17,INK,81,true)

