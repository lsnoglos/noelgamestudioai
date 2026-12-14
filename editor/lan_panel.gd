extends RefCounted
const Policy=preload("res://runtime/lan_config.gd")
const UI=preload("res://editor/ui.gd")

static func change(app,key,value):
	var next=app.db.data.duplicate(true)
	var op=next.get("lan",Policy.DEFAULT).duplicate()
	op.erase("version")
	op.tool="lan.configure"
	op[key]=value
	if Policy.configure(next,op): app.commit(next,"Multijugador · "+op.mode)

static func draw(p):
	var cfg=p.d.get("lan",Policy.DEFAULT)
	p.section("Partidas en red local")
	p.text("La opción LAN añade un botón al menú de juego. El modo individual sigue disponible.")
	UI.choice(p.body,Policy.MODES,cfg.mode,func(v):change(p.app,"mode",v))
	if cfg.mode!="LAN": return
	UI.number(p.body,"Jugadores máximos",cfg.players,2,4,1,func(v):change(p.app,"players",v))
	UI.check(p.body,"Descubrimiento automático",cfg.discovery,func(v):change(p.app,"discovery",v))
	p.section("Probar con otra persona")
	p.text("Abre la misma versión en dos equipos conectados a la misma red. En Multijugador, crea una sala en uno y elige la sala o escribe la IP del anfitrión en el otro.")
	p.text("Seleccionen el circuito, revisen el taller y pulsen Listo. El anfitrión inicia la carrera.")
	p.section("Windows y Android")
	p.text("Usa una red de confianza. UDP 31878 para jugar y 31879 para anuncios. La exportación Web conserva solo el modo individual.")
