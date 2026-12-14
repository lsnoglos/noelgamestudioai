extends RefCounted
const FIELD=preload("res://runtime/race_field.gd")
const SKY=Color("102438f7")
const BASE=Color("071421f7")
const AQUA=Color("63edd6")
const SOFT=Color("bcd1e1")
const GOLD=Color("ffd05e")
var net
var nick
var ip

func setup(adapter):
	net=adapter
	nick=edit("Tu nombre",16)
	nick.text="Piloto "+str(randi_range(100,999))
	ip=edit("192.168.1.20",15)
	ip.virtual_keyboard_type=LineEdit.KEYBOARD_TYPE_DEFAULT
	ip.text_submitted.connect(func(_s):net.command("lan/connect"))

func edit(hint,length):
	var node=LineEdit.new()
	node.placeholder_text=hint
	node.max_length=length
	node.alignment=HORIZONTAL_ALIGNMENT_CENTER
	node.visible=false
	node.add_theme_color_override("font_color",Color.WHITE)
	node.add_theme_color_override("font_placeholder_color",SOFT)
	for variant in ["normal","focus"]:
		var style=StyleBoxFlat.new()
		style.bg_color=Color("19334d")
		style.set_corner_radius_all(9)
		style.border_color=AQUA if variant=="focus" else Color("41647f")
		style.set_border_width_all(2 if variant=="focus" else 1)
		node.add_theme_stylebox_override(variant,style)
	net.game.hud.add_child(node)
	return node

func layout():
	var h=net.game.hud
	var u=minf(h.size.x/h.w,h.size.y/h.h)
	var show=net.active and net.room.phase=="browse" and u>0
	for node in [nick,ip]:
		node.visible=show
		if not show: continue
		node.add_theme_font_size_override("font_size",maxi(12,roundi(u*16)))
		node.position=(h.size-Vector2(h.w,h.h)*u)*.5+Vector2(27,119 if node==nick else 466)*u
		node.size=Vector2(346 if node==nick else 211,48)*u

func title(h,headline,sub):
	h.panel(10,16,380,688,BASE,22)
	h.label(headline,27,57,25,Color.WHITE,277,0,true)
	h.panel(317,32,55,30,Color("174644"),8)
	h.label("LAN",318,53,14,AQUA,53,1,true)
	h.label(sub,28,85,13,SOFT,342)

func draw(h):
	var r=net.room
	if r.phase in ["browse","joining"]:
		title(h,"Multijugador","Misma red local   /   Windows y Android")
		if r.phase=="browse":
			h.label("NOMBRE DE PILOTO",28,109,11,AQUA)
			h.button("lan/host","Crear sala",27,179,346,48,true)
			h.label("SALAS CERCANAS",28,259,12,AQUA,-1,0,true)
			if not r.found:
				h.panel(27,274,346,135,SKY)
				h.center("Buscando salas…" if r.settings.discovery else "Búsqueda desactivada",330,16)
				h.center("También puedes conectarte por IP.",361,13,SOFT)
			var k=0
			for address in r.found:
				var f=r.found[address]
				h.button("lan/ip/"+address,"%s    ·    %s    ·    %d/%d"%[f[0],address,f[1],f[2]],27,271+k*51,346,44)
				k+=1
				if k==3: break
			h.label("IP DEL ANFITRIÓN",28,452,12,AQUA,-1,0,true)
			h.button("lan/connect","Unirme",247,466,126,48,true)
			h.center("El modo individual conserva su propio progreso.",555,13,SOFT)
		else: h.center("Conectando…",310,22,AQUA)
		h.center(r.message,601,15,GOLD)
		h.button("lan/leave","Volver",27,631,346,49)
	elif r.phase=="lobby":
		title(h,"Sala de espera",("Tu IP   " if r.hosting else "Anfitrión   ")+r.address)
		h.label("CIRCUITO",27,118,12,AQUA,-1,0,true)
		h.panel(27,133,346,53,SKY)
		h.label(net.game.data.levels[r.selection].name,84,166,19,Color.WHITE,232,1,true)
		if r.hosting:
			h.button("lan/prev","‹",27,133,51,52)
			h.button("lan/next","›",322,133,51,52)
		h.label("PILOTOS   %d/%d"%[r.members.size(),r.limit],27,220,12,AQUA,-1,0,true)
		var k=0
		for id in r.members:
			var v=r.members[id]
			var y=233+k*47
			h.panel(27,y,346,40,SKY,8)
			h.label(v[0]+("   ·   Tú" if id==r.me else "")+("   ★" if id==1 else ""),39,y+26,15,Color.WHITE,214,0,true)
			h.label("Listo" if v[1] else "En espera",251,y+26,14,AQUA if v[1] else SOFT,109,2,true)
			k+=1
		var ready=r.members[r.me][1]
		h.button("lan/shop","Taller   $%d"%net.game.drive.wallet.money,27,440,165,48)
		h.button("lan/ready","Quitar listo" if ready else "Listo",202,440,171,48,not ready)
		if r.hosting: h.button("lan/start","Iniciar carrera",27,504,346,48,r.can_start())
		else: h.center("El anfitrión iniciará la carrera.",535,15,SOFT)
		h.center(r.message if r.message else "Cada piloto tiene saldo y mejoras en esta sala.",592,14,GOLD)
		h.button("lan/leave","Cerrar sala" if r.hosting else "Salir de la sala",27,631,346,49)
	else:
		title(h,"Clasificación","Tiempo de carrera   %.1f s"%maxf(0,net.clock))
		for i in net.board.size():
			var row=net.board[i]
			var y=134+76*i
			h.panel(27,y,346,65,SKY)
			h.label(str(i+1),39,y+41,23,GOLD,32,1,true)
			h.label(row.name+("   ·   Tú" if row.slot==net.slot else ""),82,y+28,16,Color.WHITE,261,0,true)
			var status=["Restaurante" if row.stop else "En carrera","Meta   %.2f s"%row.time,"Fuera","Desconexión"][row.status]
			h.label(status,82,y+50,13,AQUA)
			h.label("%d m"%roundi(row.distance),220,y+50,13,SOFT,138,2)
		if net.game.mode=="play":
			h.center("La carrera continúa mientras consultas la tabla.",479,14,SOFT)
			h.button("pause","Volver al volante",27,510,346,50,true)
		elif r.hosting and net.complete:
			h.button("lan/again","Volver a la sala",27,510,346,50,true)
		else: h.center("Esperando a los demás pilotos…" if not net.complete else "El anfitrión puede reabrir la sala.",531,15,SOFT)
		h.button("lan/leave","Cerrar sala para todos" if r.hosting else "Salir de la sala",27,631,346,49)
