extends Node2D
const City=preload("res://runtime/leon_city.gd")
const Lib=preload("res://runtime/library.gd")
const M=preload("res://runtime/model.gd")
const BRIEF=[
"IA   /   Hola, soldado. Encuentra la cura para el virus.\nTÚ   /   ¿Quién eres?\nIA   /   Soy tu IA de apoyo. Corre hacia el arma y elimina a tres infectados.",
"Busca comida en la casa marcada. Sigue la línea del mapa.",
"Cruza el Parque Central y busca un botiquín en el HEODRA.\nHay muchos infectados junto a la Catedral.",
"Hay humanos vivos tras las puertas de La Unión.\nCruza el mercado y ayúdalos.",
"Sal por el parqueo. Busca la cura en La Recolección.",
"Cruza el jardín de la UNAN. Despeja el acceso y corre al Paraninfo.",
"Usa el rociador para curarlos. Lleva el frasco al atrio de San Juan."]
const DONE=["Zona despejada. Ya tienes cómo defenderte.","Muy bien, cada vez nos hacemos más fuertes.","Descansa, soldado.","Ahora sabes que no estás solo. Iremos por la cura y regresaremos.","Está cerrado. Los investigadores huyeron al Paraninfo de la UNAN.","¡Llegamos a la cura! Ahora rocíala cuando intenten atacarte.","Bien hecho, soldado. Has salvado el mundo."]
var save_path="user://leon_ceniza_1.cfg"
var city=City.new()
var cam=Camera3D.new()
var lib=Lib.new()
var hero=Vector2(0,48)
var yaw=0.0
var pitch=0.0
var phase="intro"
var timer=0.0
var stage=0
var hp=100.0
var ammo=0
var gun=0
var armed=false
var killed=0
var foes=[]
var people=[]
var pickups=[]
var shots=[]
var route=[]
var cooldown=0.0
var hurt=0.0
var flash=0.0
var bite=false
var combo=""
var held=null
var full_combo=""
var grip_time=0.0
var fingers={}
var stick=Vector2.ZERO
var trigger=false
var desktop=false
var size2=Vector2(1280,720)
var weapon
var sprayer
var exit_game=Callable()
var cfg=ConfigFile.new()
var clock=0.0
var charge=0.0
var maxhp=100
var checkpoint=0
var previous_mouse
var tints={}
var previous_cam
var intro_origin=Vector2(0,53)
func _ready():
	previous_mouse=Input.mouse_mode
	previous_cam=get_viewport().get_camera_3d()
	add_child(city)
	city.build()
	add_child(cam)
	cam.current=true
	cam.near=.045
	cam.fov=77
	cam.far=105
	cfg.load(save_path)
	checkpoint=clampi(int(cfg.get_value("campaign","stage",0)),0,6)
	weapon=city.prop(12,Vector3.ZERO)
	weapon.reparent(cam,false)
	weapon.position=Vector3(.26,-.34,-.57)
	weapon.scale=Vector3.ONE*.51
	weapon.hide()
	sprayer=city.prop(17,Vector3(49,0,-98))
	hero=intro_origin
	for i in 4:
		person(Vector2(i-1.5,49-i*.65),"run")
	for i in 8: spawn(Vector2(i%4-1.5,37-i/4*1.8),i%2==0)
	phase="menu"
	position_camera()

func _exit_tree():
	Input.mouse_mode=previous_mouse
	if is_instance_valid(previous_cam): previous_cam.current=true

func v(p,h=0.0): return Vector3(p.x,h,p.y)
func flat(n): return Vector2(n.position.x,n.position.z)
func actor(id,p,clip,color):
	var body=lib.fetch({"file":id+".glb"},"")
	if not body: body=city.prop(5,Vector3.ZERO)
	else: city.add_child(body)
	body.position=v(p)
	if color!=Color.WHITE:
		for mi in body.find_children("*","MeshInstance3D",true,false):
			if not mi.mesh: continue
			for surface in mi.mesh.get_surface_count():
				var mat=mi.mesh.surface_get_material(surface)
				if not mat is BaseMaterial3D: continue
				var key=str(mat.get_instance_id())+color.to_html()
				if not tints.has(key):
					var copy=mat.duplicate()
					copy.albedo_color*=color
					tints[key]=copy
				mi.set_surface_override_material(surface,tints[key])
	Lib.animate(body,{"animations":M.ANIMS},clip)
	return body

func person(p,clip,h=0.0):
	var n=actor("barbarian" if people.size()%2 else "rogue_hooded",p,clip,Color.WHITE)
	n.position.y=h
	people.append(n)
	return n

func spawn(p,fast):
	var n=actor("barbarian" if fast else "rogue_hooded",p,"run" if fast else "walk",Color("a9ca65") if fast else Color("77b77d"))
	foes.append({"n":n,"fast":fast,"life":2 if fast else 3,"wait":1.3,"shock":0.0,"burn":0.0,"base":p})

func clear_units():
	for f in foes: f.n.queue_free()
	for n in people: n.queue_free()
	for s in shots: s.n.queue_free()
	for p in pickups: p.n.queue_free()
	foes.clear()
	people.clear()
	shots.clear()
	pickups.clear()
	held=null
	combo=""
	release_controls()

func release_controls():
	fingers.clear()
	stick=Vector2.ZERO
	trigger=false

func target(): return route.front() if route.size() else City.Sites[stage]
func forward(): return Vector2(sin(yaw),-cos(yaw))
func orient():
	var delta2=target()-hero
	yaw=atan2(delta2.x,-delta2.y)
	pitch=0
	position_camera()

func position_camera():
	cam.position=v(hero,1.62)
	cam.rotation=Vector3(pitch,-yaw,0)

func pickup(p,id):
	var n=city.prop(id,v(p,.3))
	pickups.append({"n":n,"id":id})

func begin(i):
	clear_units()
	stage=i
	phase="brief"
	timer=0
	killed=0
	charge=0
	bite=false
	cooldown=0
	flash=0
	hurt=0
	maxhp=100+stage*16
	hp=maxhp
	ammo=36+stage*3
	armed=i>0
	gun=2 if i==6 else 0
	weapon.visible=armed
	update_weapon()
	hero=[Vector2(0,48),Vector2(0,42),Vector2(-24,24),Vector2(0,24),Vector2(24,-24),Vector2(24,-48),Vector2(0,-48)][i]
	route=[[],[Vector2(0,24)],[Vector2(-24,0),Vector2.ZERO],[Vector2(0,0),Vector2(24,0)],[],[],[Vector2(0,-72),Vector2(48,-72)]][i].duplicate()
	var path=[hero]+route+[City.Sites[i]]
	if i==0: pickup(City.Sites[0],12)
	if i==1: pickup(City.Sites[i],16)
	if i==2: pickup(City.Sites[i],14)
	if i==3 or i==5:
		for j in 5: person(City.Sites[i]+Vector2(5+j*1.7,-3.22),"idle",3.97 if i==5 else 0.0)
	for j in range(1,path.size()):
		var a=path[j-1]
		var b=path[j]
		if i>0 and i<6: pickup(a.lerp(b,.42)+Vector2(1,0),15)
		if i>2 and j==1: pickup(a.lerp(b,.66),16)
	var count=[3,6,9,10,11,12,14][i]
	for j in count:
		var segment=1+j%(path.size()-1)
		var p=path[segment-1].lerp(path[segment],.44+.54*float(j)/count)
		if i==0: p=Vector2(0,35-j*3)
		if i==4: p.x+=(-2.15 if j%2 else 2.15)
		spawn(p+Vector2(randf_range(-1,1),randf_range(-1,1)),(j+i)%3!=0)
	orient()
	checkpoint=i
	cfg.set_value("campaign","stage",i)
	cfg.save(save_path)

func walk(p,d):
	var q=p+d
	q.x=clampf(q.x,-48,72)
	q.y=clampf(q.y,-120,72)
	if absf(q.x-snappedf(q.x,24))>3.3 and absf(q.y-snappedf(q.y,24))>3.3:
		if absf(p.x-snappedf(p.x,24))<=3.3: q.x=p.x
		else: q.y=p.y
	return q

func steer(p,dest):
	var a=p.snapped(Vector2(24,24))
	var b=dest.snapped(Vector2(24,24))
	if absf(p.x-dest.x)<3.2 or absf(p.y-dest.y)<3.2: return dest
	if absf(p.x-a.x)>2.8: return Vector2(a.x+24*signf(dest.x-a.x),a.y) if absf(dest.x-a.x)>12 else a
	if absf(p.y-a.y)>2.8: return Vector2(a.x,a.y+24*signf(dest.y-a.y)) if absf(dest.y-a.y)>12 else a
	return Vector2(b.x,a.y) if a.x!=b.x else b

func clear_line(p,q):
	var steps=ceili(p.distance_to(q))
	for j in range(1,steps):
		var a=p.lerp(q,float(j)/steps)
		if absf(a.x-snappedf(a.x,24))>3.7 and absf(a.y-snappedf(a.y,24))>3.7: return false
	return true

func damage(n):
	hp-=n
	hurt=.33
	if hp<=0:
		phase="dead"
		release_controls()

func struggle(letter):
	if held==null: return
	if letter==combo.left(1):
		combo=combo.substr(1)
		if combo=="":
			held.shock=1.2
			held.wait=2
			held=null
	else: grip_time-=.35

func fire():
	if not armed or held!=null or cooldown>0 or (ammo<=0 and gun!=2): return
	if gun!=2: ammo-=1
	cooldown=[.19,.35,.16][gun]
	flash=.11
	var best=null
	var dist=28.0
	for f in foes:
		if f.life<=0: continue
		var delta2=flat(f.n)-hero
		var depth=delta2.dot(forward())
		if depth>0 and depth<dist and absf(delta2.cross(forward()))<.81+.1*depth and clear_line(hero,flat(f.n)):
			best=f
			dist=depth
	var tip=cam.global_position-cam.global_basis.z*dist
	if best!=null:
		tip=best.n.position+Vector3.UP
		best.life-=2 if gun!=0 else 1
		if gun==1:
			best.shock=.68
			Lib.animate(best.n,{"animations":M.ANIMS},"hit",false)
		else: best.burn=.34
	orb(cam.global_position+cam.global_basis.x*.22-Vector3.UP*.18,tip,["ff7735","54cdff","55ffbc"][gun],false)

func orb(a,b,color,hostile):
	var n=MeshInstance3D.new()
	var m=SphereMesh.new()
	m.radius=.145
	m.height=.29
	m.radial_segments=8
	m.rings=4
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(color)
	m.material=mat
	n.mesh=m
	city.add_child(n)
	n.position=a
	shots.append({"n":n,"dest":b,"hostile":hostile})

func combat(dt):
	for s in shots.duplicate():
		s.n.position=s.n.position.move_toward(s.dest,dt*(8 if s.hostile else 64))
		if s.hostile and flat(s.n).distance_to(hero)<.77:
			damage(9+stage)
		elif s.n.position.distance_to(s.dest)>.01: continue
		shots.erase(s)
		s.n.queue_free()
	for f in foes.duplicate():
		var n=f.n
		var p=flat(n)
		f.wait-=dt
		if f.shock>0 or f.burn>0:
			f.shock-=dt
			f.burn-=dt
			n.rotation.z=.17*sin(clock*43)
			if f.burn<=0 and f.shock<=0:
				n.rotation.z=0
				if f.life>0: Lib.animate(n,{"animations":M.ANIMS},"run" if f.fast else "walk")
				if f.life<=0:
					foes.erase(f)
					killed+=1
					if gun==2:
						for part in n.find_children("*","MeshInstance3D",true,false):
							if part.mesh:
								for idx in part.mesh.get_surface_count(): part.set_surface_override_material(idx,null)
						Lib.animate(n,{"animations":M.ANIMS},"idle")
					else: Lib.animate(n,{"animations":M.ANIMS},"death",false)
					people.append(n)
			continue
		var dist=p.distance_to(hero)
		if dist>32 or (stage==0 and not armed): continue
		if dist>1.45:
			for other in foes:
				if other==f: continue
				var push=p-flat(other.n)
				if push.length_squared()<1.21: p=walk(p,push.normalized()*dt*1.7)
		var dir=steer(p,hero)-p
		n.rotation.y=atan2(dir.x,dir.y)
		if held==f:
			grip_time-=dt
			if grip_time<=0:
				bite=true
				held=null
				f.wait=3
				damage(24+stage)
			continue
		if dist>(1.17 if f.fast else 10) or not clear_line(p,hero):
			var speed=(3.25 if f.fast else 1.65)+stage*.18
			n.position=v(walk(p,dir.normalized()*dt*speed))
		elif f.wait<=0 and held==null:
			f.wait=2.6
			if f.fast:
				held=f
				Lib.animate(n,{"animations":M.ANIMS},"attack",false)
				combo=["ABCD","BDAC","CADB"].pick_random()
				full_combo=combo
				grip_time=3.8
				release_controls()
			else: orb(n.position+Vector3.UP*1.3,v(hero,1.2),"99ff31",true)
	if ammo==0 and gun!=2 and not pickups.any(func(p):return p.id==15 and flat(p.n).distance_to(hero)<8):
		pickup(walk(hero,-forward()*2),15)

func tick(dt):
	if held==null:
		var axis=stick
		if desktop:
			axis+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		hero=walk(hero,axis.limit_length().rotated(yaw)*dt*6)
		if trigger: fire()
	position_camera()
	for p in pickups.duplicate():
		p.n.rotation.y+=dt
		if flat(p.n).distance_to(hero)>1.75: continue
		match p.id:
			12: armed=true; weapon.show()
			15: ammo+=24
			16: hp=minf(maxhp,hp+45)
			14: hp=maxhp; bite=false
		p.n.queue_free()
		pickups.erase(p)
	combat(dt)
	if phase!="play": return
	if route.size() and hero.distance_to(target())<3: route.pop_front()
	var near=hero.distance_to(City.Sites[stage])<2.5
	if stage==5:
		if foes.is_empty():
			if charge<=0: charge=8.0
			charge-=dt
			if charge<=0 and not near:
				for j in 4: spawn(Vector2(j-2,-48),true)
				return
			if near: finish()
	elif stage==0:
		if killed>=3: finish()
	elif near and route.is_empty() and held==null and (stage not in [1,2] or not pickups.any(func(p):return p.id in [14,16])):
		finish()

func finish():
	phase="end"
	timer=0
	release_controls()
	weapon.hide()
	if stage==6:
		cfg.set_value("campaign","stage",0)
		cfg.save(save_path)
		hero=Vector2(49,-94)
		yaw=0
		pitch=.12
		position_camera()
		var vial=city.prop(15,Vector3(49,1.4,-95))
		vial.scale=Vector3(.44,1.7,.5)
		create_tween().tween_property(vial,"position",Vector3(49,1.5,-98),1.6)

func _process(dt):
	size2=get_viewport_rect().size
	dt=minf(dt,.066)
	clock+=dt
	city.flicker(clock,cam.position)
	timer+=dt
	cooldown-=dt
	flash-=dt
	hurt-=dt
	if phase=="intro":
		hero.y-=dt*2.0
		hero.x=clampf(hero.x+(stick.x+int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)))*dt*3,-3,3)
		position_camera()
		for n in people:
			if timer<1.9: n.position.z-=dt*2.9
			else: Lib.animate(n,{"animations":M.ANIMS},"death",false)
			n.rotation.y=PI
		for f in foes:
			if timer<2.25: f.n.position.z+=dt*2.5
			if timer>1.7: Lib.animate(f.n,{"animations":M.ANIMS},"attack")
		if timer>3.7: begin(0)
	elif phase=="play":
		tick(dt)
	elif phase=="end":
		if stage in [1,2,3,4,5] and timer<1.55:
			var mark=City.Sites[stage]+Vector2(8,-4)
			var focus=v(mark,4.7 if stage==5 else 1.75)
			cam.look_at(focus)
			if stage in [1,2,5]: cam.position=cam.position.move_toward(v(mark+Vector2(0,1.2),1.58),dt*5.2)
		if stage==3 and timer>=1.55: cam.rotation.y=lerpf(cam.rotation.y,-PI*.5,dt*2)
		if stage==4 and timer>=1.55: cam.rotation.x=lerpf(cam.rotation.x,-1.0,dt)
		if stage==6:
			cam.position+=Vector3(0,dt*2,dt*2)
			cam.look_at(sprayer.position+Vector3.UP*3)
			if timer>9: phase="credits"; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		elif timer>3.1: begin(stage+1)
	weapon.position.z=-.57+maxf(flash,0)*.55
	queue_redraw()

func label(s,p,sz=21,c=Color.WHITE,align=HORIZONTAL_ALIGNMENT_LEFT,w=-1):
	var font=ThemeDB.fallback_font
	draw_string_outline(font,p,s,align,w,sz,5,Color("111824"))
	draw_string(font,p,s,align,w,sz,c)
func center(s,y,sz=24,c=Color.WHITE):
	label(s,Vector2(0,y),sz,c,HORIZONTAL_ALIGNMENT_CENTER,size2.x)
func point(i):
	return size2*.5+Vector2((i-1.5)*114,55 if i%2 else -10)
func radar():
	var origin=Vector2(size2.x-128,148)
	draw_rect(Rect2(origin-Vector2(105,128),Vector2(211,245)),Color("101d29e6"))
	var scale2=1.26
	var base=origin+Vector2(-13,25)
	for i in range(-2,4):
		draw_line(base+Vector2(i*24,-103)*scale2,base+Vector2(i*24,54)*scale2,Color("55616c"),4)
	for i in range(-4,3):
		draw_line(base+Vector2(-48,i*24)*scale2,base+Vector2(72,i*24)*scale2,Color("55616c"),4)
	var prev=hero
	for p in route+[City.Sites[stage]]:
		draw_line(base+prev*scale2,base+p*scale2,Color("ffd68b"),3)
		prev=p
	for f in foes: draw_circle(base+flat(f.n)*scale2,3,Color("ff6249"))
	for pick in pickups: draw_circle(base+flat(pick.n)*scale2,3,Color("bff554"))
	draw_circle(base+target()*scale2,6,Color("ffd68b"))
	var pos=base+hero*scale2
	draw_line(pos,pos+forward()*13,Color.WHITE,3)
	draw_circle(pos,5,Color("42fff0"))
	label("N ↑   /   LEÓN",origin+Vector2(-90,-99),15)
func _draw():
	var w=size2.x
	var h=size2.y
	var mint=Color("69f4d8")
	var gold=Color("ffd493")
	if phase=="play":
		for j in 36:
			var ash=Vector2(fposmod(j*271+clock*31+sin(j+clock)*12,w),fposmod(j*131+clock*43,h))
			draw_circle(ash,1.5,Color("ffe1ac88"))
		for p in pickups:
			var top=p.n.position+Vector3.UP*1.2
			if not cam.is_position_behind(top) and flat(p.n).distance_to(hero)<17:
				var spot=cam.unproject_position(top)
				label(["ARMA","","SALUD","MUNICIÓN","COMIDA"][p.id-12],spot-Vector2(35,0),16,mint)
		for f in foes:
			if (f.shock>0 or f.burn>0) and not cam.is_position_behind(f.n.position):
				var a=cam.unproject_position(f.n.position+Vector3.UP*1.85)
				var b=cam.unproject_position(f.n.position)
				var last=a
				for j in 10:
					var next=a.lerp(b,(j+1)*.1)+Vector2(sin(clock*75+j*13.7)*19,0)
					draw_line(last,next,Color("72eaff") if f.shock>0 else Color("ff922d"),4)
					last=next
		if hurt>0: draw_rect(Rect2(Vector2.ZERO,size2),Color(.8,.03,.01,hurt))
		draw_rect(Rect2(16,14,415,95),Color("141e29df"))
		label("0%d  /  %s"%[stage+1,City.TITLES[stage]],Vector2(32,47),23,gold)
		label("VIDA %d / %d    ·    NIVEL %d"%[ceili(hp),maxhp,stage+1],Vector2(32,77),18)
		draw_rect(Rect2(32,89,373*maxf(0,hp)/maxhp,6),mint)
		radar()
		var task="Sigue la ruta"
		if stage==0: task="Elimina 3 infectados  %d/3"%killed if armed else "Recoge el arma"
		if stage==2 and route.size()==2: task="Parque Central"
		if stage==5: task="Despeja el jardín · %d"%foes.size() if foes.size() else "¡Corre a la puerta! %.1f"%charge
		center(task,48,22,gold)
		var dest=target()
		if (stage==0 and armed or stage==5) and foes.size(): dest=flat(foes[0].n)
		var delta2=dest-hero
		var angle=wrapf(atan2(delta2.x,-delta2.y)-yaw,-PI,PI)
		var pointer=Vector2(w*.5,84)
		draw_line(pointer,pointer+Vector2.UP.rotated(angle)*22,mint,5)
		draw_circle(pointer+Vector2.UP.rotated(angle)*22,5,gold)
		center("%d m"%roundi(delta2.length()),127,17)
		draw_arc(size2*.5,12,0,TAU,24,Color.WHITE,2)
		draw_circle(size2*.5,3 if flash<=0 else 9,mint)
		var weapon_name=["PLASMA","ELECTROSHOT","CURA"][gun]
		center((weapon_name+"   /   "+("∞" if gun==2 else str(ammo))) if armed else "SIN ARMA",h-32,22,mint)
		if bite: center("Mordida · busca un botiquín",h-68,18,gold)
		if held!=null:
			draw_rect(Rect2(0,h*.5-130,w,264),Color("1b0e15e3"))
			center("¡SUÉLTATE!  "+combo+"    %.1f s"%grip_time,h*.5-74,27,gold)
			for i in 4:
				draw_circle(point(i),38,Color("275668"))
				label("ABCD"[i],point(i)+Vector2(-10,9),27)
			center("Traza sin levantar el dedo o pulsa las letras en orden",h*.5+119,18)
		elif not desktop:
			for pos in [Vector2(120,h-123),Vector2(w-112,h-110),Vector2(w-254,h-84)]: draw_circle(pos,61,Color("112135bc"))
			draw_circle(Vector2(120,h-123)+stick*47,24,mint)
			label("FUEGO",Vector2(w-147,h-103),19)
			label("ARMA",Vector2(w-285,h-77),18)
		else: label("WASD  ·  Ratón  ·  Clic disparar  ·  Q cambiar  ·  Esc pausa",Vector2(23,h-25),15)
		label("Ⅱ",Vector2(w-60,300),29)
		return
	if phase=="intro":
		center("¡Sigue a los supervivientes!",h*.8,25)
		for x in range(0,int(w)+16,16):
			var spill=clampf((timer-2.3)*1.1+.08*sin(x*.016)+.04*cos(x*.047),0,1)
			draw_rect(Rect2(x,0,16,h*spill),Color(.39,.025,.01,spill))
		return
	if phase=="end" and stage==6:
		if timer>1.6:
			for j in 98:
				var t=fmod(timer-1.6+j*.04,2.2)
				draw_circle(size2*.5+Vector2(sin(j*4.2)*t*143,-t*128+t*t*29),3,mint)
		if timer>4:
			draw_rect(Rect2(Vector2.ZERO,size2),Color("091525"))
			var r=h*.31
			draw_circle(size2*.5,r,Color("155f99"))
			for j in 160:
				var uv=Vector2(sin(j*72.1),cos(j*12.73))
				if uv.length()<.9 and sin(uv.x*7+uv.y*3)+cos(uv.y*9)>.32: draw_circle(size2*.5+uv*r,r*.09,Color("479b81"))
			draw_arc(size2*.5,r+6,0,TAU*clampf((timer-4)/3,0,1),100,mint,12)
			draw_circle(size2*.5,r,Color(.2,1,.76,clampf((timer-4)*.09,0,.4)))
			center(DONE[6],h*.91,31,mint)
		return
	if phase=="end":
		var lid=h*.5*smoothstep(1.7,3.1,timer)
		draw_rect(Rect2(0,0,w,lid),Color.BLACK)
		draw_rect(Rect2(0,h-lid,w,lid),Color.BLACK)
		center(DONE[stage],h*.52,24,gold)
		return
	draw_rect(Rect2(Vector2.ZERO,size2),Color("0b1721ce"))
	var title={"menu":"LEÓN  /  CENIZA","brief":"0%d   ·   %s"%[stage+1,City.TITLES[stage]],"dead":"SOLDADO CAÍDO","credits":"LEÓN  /  CRÉDITOS","pause":"PAUSA"}.get(phase,"")
	center(title,h*.29,46,gold)
	var lines=BRIEF[stage] if phase=="brief" else "WASD y ratón   /   En móvil, mueve a la izquierda y gira a la derecha.\nRecoge cajas verdes para recargar. Q o ARMA cambia de disparo."
	if phase=="credits": lines="Idea original · Noel López\nCreación · Noel López + ChatGPT\nPersonajes · Kay Lousberg (CC0)     /     Motor · Godot"
	if phase=="dead": lines="Conservas el nivel. Evita las escupidas y rompe el agarre a tiempo."
	var idx=0
	for line in lines.split("\n"):
		center(line,h*.41+idx*36,22)
		idx+=1
	draw_rect(Rect2(w*.5-196,h*.65,392,64),Color("126759"))
	center({"menu":"JUGAR  ·  MISIÓN "+str(checkpoint+1),"dead":"REINTENTAR","credits":"FIN","pause":"REANUDAR"}.get(phase,"CONTINUAR"),h*.65+42,23)
	if phase=="menu" and checkpoint: center("Nueva campaña",h*.83,20)
	if phase in ["menu","pause"]: center("Salir",h*.93,18)

func advance(p):
	if phase in ["menu","pause"] and p.y>size2.y*.88:
		if exit_game.is_valid(): exit_game.call()
		else: get_tree().quit()
		return
	if phase=="credits":
		if exit_game.is_valid(): exit_game.call()
		else: get_tree().quit()
		return
	if phase=="menu":
		if checkpoint and p.y<size2.y*.79: begin(checkpoint)
		else: phase="intro"; timer=0
	elif phase=="dead": begin(stage)
	elif phase in ["brief","pause"]: phase="play"
	if desktop: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func swap():
	if armed and stage!=6:
		gun=1-gun
		update_weapon()
func update_weapon():
	for part in weapon.get_children():
		if part is MeshInstance3D and part.position.x!=0:
			part.mesh.material.albedo_color=Color(["ff8238","59dafa","4fffb2"][gun])
func pause():
	phase="pause"
	release_controls()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func turn(d):
	yaw+=d.x*.004
	pitch=clampf(pitch-d.y*.002,-.34,.34)
func trace(p,id):
	for j in 4:
		if point(j).distance_to(p)<42:
			if fingers.get(id)!=j: struggle("ABCD"[j])
			fingers[id]=j
			return
	fingers[id]=-1
func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		desktop=true
		if e.keycode==KEY_ESCAPE and phase=="play": pause()
		elif e.keycode==KEY_ENTER: advance(size2*.5)
		elif held!=null and e.keycode in [KEY_A,KEY_B,KEY_C,KEY_D]: struggle(OS.get_keycode_string(e.keycode))
		elif e.keycode==KEY_Q: swap()
	if e is InputEventMouseMotion and desktop and phase=="play" and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: turn(e.relative)
	if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
		desktop=true
		if phase=="play": trigger=e.pressed
		elif e.pressed: advance(e.position)
	if e is InputEventScreenTouch:
		desktop=false
		var p=e.position
		if not e.pressed:
			var role=fingers.get(e.index)
			if role=="fire": trigger=false
			if role=="walk": stick=Vector2.ZERO
			if role is int and held!=null: combo=full_combo
			fingers.erase(e.index)
		elif phase not in ["play","intro"]: advance(p)
		elif held!=null and fingers.is_empty(): trace(p,e.index)
		elif held!=null: return
		elif p.distance_to(Vector2(size2.x-52,290))<45: pause()
		elif p.distance_to(Vector2(size2.x-112,size2.y-110))<76: fingers[e.index]="fire"; trigger=true
		elif p.distance_to(Vector2(size2.x-254,size2.y-84))<69: swap()
		elif p.x<size2.x*.43: fingers[e.index]="walk"; stick=((p-Vector2(120,size2.y-123))/65).limit_length()
		else: fingers[e.index]="aim"
	if e is InputEventScreenDrag:
		if held!=null and fingers.get(e.index) is int: trace(e.position,e.index)
		elif fingers.get(e.index)=="walk": stick=((e.position-Vector2(120,size2.y-123))/65).limit_length()
		elif fingers.get(e.index) in ["aim","fire"]: turn(e.relative)
