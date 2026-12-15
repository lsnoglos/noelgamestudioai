extends Control
const Drive=preload("res://runtime/drive.gd")
const Widgets=preload("res://runtime/widgets.gd")
var preview_doc={}
var preview_selection=""
const INK=Color("091322")
const PANEL=Color("0d1c30ef")
const MINT=Color("64efd6")
const SILVER=Color("c8d7e9")
const RED=Color("ff6479")
var game
var buttons={}
var unit=1.0
var origin=Vector2.ZERO
var font
var bold
var amber=Color("ffcd53")
var state
var w=400.0
var h=720.0
var page=0

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font=ThemeDB.fallback_font
	bold=FontVariation.new()
	bold.base_font=font
	bold.variation_embolden=1.1

func hit(at):
	var p=(at-origin)/unit
	for id in buttons:
		if buttons[id].has_point(p): return id
	return ""

func panel(x,y,width,height,color=PANEL,radius=12):
	var style=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	draw_style_box(style,Rect2(x,y,width,height))

func label(text,x,y,px=14,col=Color.WHITE,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT,heavy=false):
	var face=bold if heavy else font
	if width>0:
		while px>9 and face.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>width: px-=1
	draw_string(face,Vector2(x,y),str(text),align,width,px,col)

func center(text,y,px,col=Color.WHITE):
	label(text,18,y,px,col,364,HORIZONTAL_ALIGNMENT_CENTER,true)

func button(id,title,x,y,width,height,accent=false):
	var pressed=game!=null and id in game.held.values()
	panel(x,y+3,width,height,Color("040e1aa0"))
	panel(x,y,width,height,MINT if pressed else (amber if accent else PANEL))
	buttons[id]=Rect2(x,y,width,height)
	var tint=INK if accent or pressed else Color.WHITE
	if id in ["left","right","prev","next"]:
		var c=Vector2(x+width*.5,y+height*.5)
		var sign_x=1 if id in ["right","next"] else -1
		draw_colored_polygon(PackedVector2Array([c+Vector2(11*sign_x,0),c+Vector2(-8*sign_x,11),c+Vector2(-8*sign_x,-11)]),tint)
	else: label(title,x+6,y+height*.5+5,16,tint,width-12,HORIZONTAL_ALIGNMENT_CENTER,true)

func map_path(course,box,progress=-1.0,stops=[]):
	var pts=PackedVector2Array()
	var model=Drive.new()
	model.course=course
	model.wallet.round=state.wallet.round
	for i in 120:
		var f=i/119.0
		pts.append(box.position+box.size*Vector2(f,.5+model.curve(course.length*f)/65))
	draw_polyline(pts,INK,5,true)
	draw_polyline(pts,Color("f2f7fe"),2,true)
	draw_circle(pts[0],3,MINT)
	draw_circle(pts[-1],3,RED)
	for stop in stops:
		var pos=pts[clampi(roundi(stop.at/course.length*119),0,119)]
		draw_circle(pos,5,INK)
		draw_circle(pos,3.8,Color("ffe048"))
	if progress>=0:
		var i=clampi(roundi(progress*119),0,119)
		draw_circle(pts[i],6,INK)
		draw_circle(pts[i],4,MINT)

func title(t):
	panel(0,0,w,94,Color("081323eb"),0)
	label(t,20,44,25,Color.WHITE,247,0,true)
	label("$ %d"%state.wallet.money,257,43,20,amber,122,2,true)
	label("%s    /    RONDA  %02d    /    %.1f km"%[game.data.levels[game.index].name,state.wallet.round,state.wallet.metres/1000.0],21,73,13,SILVER,355)

func menu():
	draw_menu(game.data,state.wallet,game.net!=null)

func draw_menu(doc,wallet,lan):
	panel(12,24,376,109,Color("081424e4"),18)
	label("NOEL",32,77,39,Color.WHITE,113,0,true)
	label("RACING",154,77,39,amber,209,0,true)
	for j in 3:
		draw_line(Vector2(316+12*j,80),Vector2(332+12*j,44),MINT,6,true)
	center("D E   C H A T A R R A   A   L E Y E N D A",110,13,SILVER)
	panel(14,388,372,316,Color("081424dc"),20)
	label("RONDA  %02d"%wallet.round,33,420,14,MINT,154,0,true)
	label("$ %d"%wallet.money,195,420,16,amber,170,2,true)
	var layout=Widgets.race_buttons(doc)
	for id in layout:
		if id=="lan/open" and not lan: continue
		var b=layout[id]
		button(id,b[0],b[1],b[2],b[3],b[4],b[5])
		if preview_doc and id==preview_selection: draw_rect(Rect2(b[1],b[2],b[3],b[4]).grow(2),MINT,false,2)
	center("Gana dinero al pasar cerca sin chocar",678,12,SILVER)

func tracks():
	title("Circuitos")
	var total=game.data.levels.size()
	page=clampi(page,0,int((total-1)/4))
	for slot in mini(4,total-page*4):
		var i=page*4+slot
		var a=game.data.levels[i]
		var y=112+slot*128
		var id="track/"+str(i)
		buttons[id]=Rect2(16,y,368,114)
		panel(16,y,368,114)
		var biome=Drive.BIOMES.find(a.course.biome)
		var color=Color(["6296b8","7bb66d","37acca","c76853"][biome])
		panel(25,y+9,115,96,color,9)
		draw_circle(Vector2(114,y+29),11,Color("ffe9a9"))
		for j in 5:
			var x=31+j*20
			var height=15+posmod(j*17,35)
			var c=Color("1a3850") if j%2 else Color("224560")
			if biome==0:
				draw_rect(Rect2(x,y+78-height,19,height),c)
				for k in 2: draw_rect(Rect2(x+3+k*8,y+83-height,4,6),amber)
			elif biome==2: draw_rect(Rect2(x,y+56+j%2*2,21,23),Color("136597"))
			else: draw_colored_polygon(PackedVector2Array([Vector2(x-5,y+79),Vector2(x+8,y+71-height),Vector2(x+26,y+79)]),c)
		draw_colored_polygon(PackedVector2Array([Vector2(28,y+103),Vector2(77,y+61),Vector2(86,y+61),Vector2(131,y+103)]),INK)
		draw_line(Vector2(81,y+63),Vector2(79,y+103),amber,2)
		label(a.name,154,y+33,20,Color.WHITE,206,0,true)
		label("%.1f km     × %.2f tráfico"%[a.course.length/1000.0,a.course.traffic],155,y+56,13,SILVER)
		map_path(a.course,Rect2(157,y+64,202,40),-1,Drive.Journey.layout(a))
	if total>4:
		button("prev","‹",16,638,56,49)
		button("next","›",328,638,56,49)
	button("menu","Volver",82,638,236,49)

func garage():
	title("Taller")
	panel(10,295,380,407,Color("081424ed"),18)
	label("TU COCHE   /   "+state.car.label.to_upper(),25,325,15,MINT,225,0,true)
	label("%d km/h"%[state.max_speed()*3.6],250,325,15,Color.WHITE,121,2,true)
	for i in Drive.PARTS.size():
		var x=22+i%2*183
		var y=340+int(i/2)*56
		var level=state.wallet.parts[i]
		if i==1 and not "boost" in state.service.enabled:
			panel(x,y,173,49)
			label("Turbo sin instalar",x+9,y+29,14,SILVER)
			continue
		var full=level>=Drive.CAPS[i]
		var available=state.wallet.money>=state.price(i) and not full
		panel(x,y,173,49,Color("214a51" if available else "1b2d41"),8)
		label(("Turbo  ·  %.1f s"%state.service.recharge(level)) if i==1 else ("Recarga N₂" if i==5 else Drive.PARTS[i]),x+10,y+20,14,Color.WHITE,150,0,true)
		label("%d / %d"%[level,Drive.CAPS[i]],x+10,y+39,12,SILVER)
		label("MÁX." if full else "$ %d"%state.price(i),x+68,y+39,13,MINT if full else amber,95,2,true)
		buttons["buy/"+str(i)]=Rect2(x,y,173,49)
	if game.net and game.net.active:
		button("lan/back","Volver a la sala",22,633,352,48,true)
	else:
		button("menu","Volver",22,633,170,48)
		button("tracks","Correr",204,633,170,48,true)

func settings():
	title("Controles")
	panel(16,124,368,548)
	for pair in [["auto","Aceleración automática",151],["tilt","Inclinación",215]]:
		button(pair[0],pair[1]+("   ·   Sí" if state.prefs[pair[0]] else "   ·   No"),32,pair[2],336,50,state.prefs[pair[0]])
	button("calibrate","Calibrar en posición neutra",32,279,336,48)
	for item in [["sensitivity","Sensibilidad",.2,345],["dead","Zona muerta",.05,412]]:
		var key=item[0]
		button(key+"/-"+str(item[2]),"−",32,item[3],54,46)
		button(key+"/"+str(item[2]),"+",314,item[3],54,46)
		center(item[1]+"   %.2f"%state.prefs[key],item[3]+29,15)
	center("Los botones siempre están disponibles.",494,14,SILVER)
	var keys=game.data.keys
	center("%s / %s   Girar     %s / %s   Acelerar y frenar"%[keys.left,keys.right,keys.forward,keys.back],526,13)
	center("%s   Saltar    %s   Turbo    %s   Pausa"%[keys.jump,keys.sprint,keys.pause],553,13)
	button("back","Volver",32,595,336,50,true)

func dashboard():
	var f=clampf(state.distance/state.course.length,0,1)
	panel(11,14,378,130,Color("071321e9"),15)
	label("%03d"%roundi(state.speed*3.6),24,58,35,Color.WHITE,88,0,true)
	label("KM/H",108,57,11,SILVER)
	label("$ %d"%state.wallet.money,156,45,20,amber,139,0,true)
	draw_texture_rect(game.road.heart_texture(),Rect2(155,51,18,18),false)
	label("%d"%state.lives,178,67,16,RED,47,0,true)
	if game.net and game.net.active:
		label("PUESTO %d/%d"%[game.net.position_in_race,game.net.names.size()],221,67,12,MINT)
	else: label("NIV. %02d"%state.level(),229,67,13,MINT)
	button("pause","II",326,25,49,46)
	label("%.2f  /  %.1f km"%[state.distance/1000,state.course.length/1000.0],24,92,13,SILVER)
	panel(24,102,149,6,Color("415067"),3)
	if f>.01: panel(24,102,149*f,6,MINT,3)
	var j=state.service
	map_path(state.course,Rect2(201,78,161,34),f,j.stops)
	buttons.map=Rect2(185,73,189,42)
	if "energy" in j.enabled:
		var tint=MINT if j.energy>35 else RED
		label("ENERGÍA  %d %%"%ceili(j.energy),24,132,12,tint,115,0,true)
		panel(142,123,225,7,Color("324258"),3)
		if j.energy>=1: panel(142,123,225*j.energy*.01,7,tint,3)
	if game.ttl>0: toast(151)
	for stop in j.stops:
		var dist=stop.at-state.distance
		if stop.index==j.departed or dist< -10 or dist>maxf(156,state.brake_distance()+80): continue
		var hint="Mantente a la derecha"
		if dist<=state.brake_distance()+8: hint="¡Frena en la bahía derecha!"
		if absf(dist)<10.6 and state.speed<=.1:
			hint="Mantén el freno" if state.lane>=j.side+1.25 else "Gira más a la derecha"
		var line=194 if game.ttl>0 else 151
		panel(22,line,356,53,Color("101822ef"))
		center(stop.name+"    ·    %d m"%maxi(0,roundi(dist)),line+21,15,Color("ffe04e"))
		center(hint,line+42,14)
		break
	var turbo="boost" in j.enabled
	var bw=103 if turbo else 199
	panel(13,547,237 if turbo else 374,60)
	var y=568 if turbo else 584
	label("N₂",26,y,14,MINT,-1,0,true)
	panel(83,y-9,bw,7,Color("304459"),3)
	if state.charge>.015: panel(83,y-9,bw*state.charge,7,MINT,3)
	label("%d / 3"%state.jumps,bw+92,y,13,Color.WHITE,46,1,true)
	if turbo:
		label("Turbo",26,595,14,amber,-1,0,true)
		panel(83,586,bw,7,Color("304459"),3)
		var fraction=j.boost_left/j.duration if j.boost_left>0 else j.boost_charge
		if fraction>.015: panel(83,586,bw*fraction,7,amber,3)
		label("%d / 3"%j.boost_count,195,595,13,Color.WHITE,46,1,true)
		var wait=j.recharge(state.wallet.parts[1])*(1-j.boost_charge)
		button("turbo","TURBO" if j.boost_count or j.boost_left>0 else "%.1f s"%wait,261,547,127,60,j.boost_count>0 and not j.boost_left)
	var left=game.data.touch.left
	var a=244 if left else 12
	var b=12 if left else 244
	button("left","◀",a,626,68,70)
	button("right","▶",a+76,626,68,70)
	button("jump","Saltar",164,618,72,78,state.jumps>0)
	button("backward","Freno",b,626,68,70)
	button("forward","Gas",b+76,626,68,70,true)

func food_menu():
	var j=state.service
	panel(10,323,380,386,Color("081423f4"),18)
	center(j.stops[j.active].name,358,23,amber)
	center("Energía %d %%    /    Saldo $%d"%[ceili(j.energy),state.wallet.money],385,16,MINT)
	for i in j.menu.size():
		var food=j.menu[i]
		var x=21+(i%2)*183
		var y=404+floori(i/2.0)*73
		var ok=food.price<=state.wallet.money and j.energy<100
		panel(x,y,174,64,Color("1e4148" if ok else "192a40"))
		label("%d   %s"%[i+1,food.name],x+12,y+24,15,Color.WHITE if ok else SILVER,150,0,true)
		label("$%d"%food.price,x+12,y+49,16,amber if ok else SILVER,74,0,true)
		label("+%d %%"%food.gain,x+83,y+49,16,MINT,78,2,true)
		buttons["meal/"+str(i)]=Rect2(x,y,174,64)
	button("leave","Salir sin comprar",21,638,357,53)
	if game.ttl>0: toast(274)

func toast(y):
	panel(15,y,370,37,Color("081323ec"))
	center(game.notice,y+24,14,amber)

func _draw():
	if preview_doc:
		unit=minf(size.x/w,size.y/h)
		if unit<=0: return
		origin=(size-Vector2(w,h)*unit)*.5
		draw_set_transform(origin,0,Vector2.ONE*unit)
		buttons.clear()
		amber=Color(preview_doc.menu.accent)
		draw_rect(Rect2(0,0,w,h),Color("263d4b"))
		draw_menu(preview_doc,{"round":1,"money":0},preload("res://runtime/lan_config.gd").enabled(preview_doc))
		return
	if not game or not game.road: return
	state=game.drive
	amber=Color(game.data.menu.accent)
	unit=minf(size.x/w,size.y/h)
	if unit<=0: return
	origin=(size-Vector2(w,h)*unit)*.5
	draw_set_transform(origin,0,Vector2.ONE*unit)
	buttons.clear()
	if game.net and game.net.active and (game.mode in ["lan","lanboard"] or (game.mode=="play" and game.net.standings_open)):
		game.net.screen.draw(self)
		return
	match game.mode:
		"menu": menu()
		"tracks": tracks()
		"garage": garage()
		"settings": settings()
		"visit","departure": pass
		"diner": food_menu()
		"play":
			dashboard()
			if game.net and game.net.active and game.net.clock<0:
				panel(135,274,130,106,PANEL,18)
				center(str(ceili(-game.net.clock)),351,64,amber)
		"map":
			title("Mapa general")
			panel(12,231,376,236)
			center(game.data.levels[game.index].name,268,22)
			map_path(state.course,Rect2(32,277,332,129),state.distance/state.course.length,state.service.stops)
			if state.service.stops: center("●  Restaurante   ·   Frena en la bahía derecha",415,13,Color("ffe048"))
			center("%d m de %d m"%[state.distance,state.course.length],442,16,MINT)
			button("play","Seguir",42,514,316,52,true)
		_:
			panel(14,122,372,481,Color("091523f0"),18)
			center({"paused":"Pausa","win":"¡Meta alcanzada!","lose":"Sin energía" if state.service.energy<=.000001 else game.data.menu.lose,"reset":"¿Nueva partida?"}.get(game.mode,"Carreras"),195,27,amber)
			if game.mode=="reset":
				center("Se reiniciarán el dinero y las mejoras.",249,15)
				button("reset","Reiniciar progreso",38,333,324,52,true)
				button("menu","Conservar partida",38,411,324,52)
			else:
				center("%.2f km    /    $ %d    /    Nivel %d"%[state.distance/1000,state.wallet.money,state.level()],247,16)
				if game.mode=="paused":
					button("pause","Reanudar",38,285,324,50,true)
					button("map","Mapa general",38,350,324,50)
					button("settings","Controles",38,415,324,50)
				else:
					button("restart","Siguiente ronda" if game.mode=="win" else "Volver a jugar",38,285,324,50,true)
					button("tracks","Circuitos",38,350,324,50)
					button("garage","Taller",38,415,324,50)
				button("finish","Finalizar partida",38,480,324,50)
	if game.ttl>0 and game.mode in ["garage","settings"]: toast(95)
	if game.fade>0: draw_rect(Rect2(-size/unit,3*size/unit),Color(0,0,0,game.fade))
