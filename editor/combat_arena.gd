extends RefCounted
## An editable network laboratory made from the existing library.
## This is a demonstration, not a new hardcoded runtime.
const M=preload("res://runtime/model.gd")
const C=preload("res://runtime/capsules.gd")
const Policy=preload("res://runtime/lan_config.gd")

static func create():
	var d=M.create("Noel Combat · Arena de pruebas")
	d.genre="Combate futurista"
	d.style="Laboratorio 3D estilizado"
	d.goal="Entrena solo o crea una partida LAN por equipos"
	d.menu.play="Entrenamiento individual"
	d.menu.accent="#65d8ff"
	d.graphics.distance=120
	var a=d.levels[0]
	a.name="Base Omega · prototipo"
	a.width=64
	a.depth=64
	a.ground="#4e5864"
	var avenue=M.read("res://assets/avenue.json")
	for key in ["tower","hotel","lamp"]:
		d.assets[key]=avenue[key].duplicate(true)
	var hero=M.instance("knight",d.assets.knight,0,0)
	a.objects.append(hero)
	for side in [-1,1]:
		var base=M.instance("cabana",d.assets.cabana,0,side*22)
		base.tint="#a1bed4" if side<0 else "#c7a29a"
		base.angle=0 if side<0 else 180
		a.objects.append(base)
		for x in [-18,18]:
			var tower=M.instance("tower",d.assets.tower,x,side*23)
			tower.scale=.7
			a.objects.append(tower)
		for z in [-16,0,16]:
			var cover=M.instance("roca",d.assets.roca,side*10,z)
			cover.tint="#74899b"
			a.objects.append(cover)
		var lamp=M.instance("lamp",d.assets.lamp,side*7,side*14)
		a.objects.append(lamp)
		var foe=M.instance("skeleton_warrior",d.assets.skeleton_warrior,side*13,side*5)
		a.objects.append(foe)
	C.install(d,a,"arena",300)
	C.install(d,a,"light",17)
	C.install(d,a,"reflections",1.3)
	Policy.configure(d,{"tool":"lan.configure","mode":"LAN","players":4,"discovery":true})
	return d
