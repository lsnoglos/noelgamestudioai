extends RefCounted
const T=preload("res://runtime/tableau.gd")
const F=preload("res://editor/platforms.gd")
const ROWS=[
	["Las últimas voces",0,"Soldado, ¿me escuchás? Soy Alba. El virus llegó a León. Hay una cura y vamos a encontrarla juntos.","Despeja la calle y alcanza la baliza.",[1,1,2]],
	["Una mesa para dos",0,"Hay comida tras la puerta azul. Guardá una ración. Tal vez encontremos a alguien más.","Recupera las provisiones al final de la calle.",[1,2,1,3,1]],
	["Las campanas",1,"Antes las campanas llamaban a misa. Hoy nos dicen dónde quedan sobrevivientes. Cruzá el parque.","Abre paso al hospital HEODRA.",[3,1,2,1,3,2]],
	["Todavía respiran",2,"Descansá un instante. Escucho voces en La Unión. Llevemos el botiquín.","Recoge el botiquín y alcanza la salida.",[2,3,2,1,1,3,2]],
	["Tras el vidrio",3,"Están vivos. Les prometí que volveríamos. En la Recolección alguien dejó un mensaje.","Protege a las familias y llega al parqueo.",[3,2,2,1,3,1,2,1]],
	["La última fórmula",4,"La iglesia está cerrada. Los investigadores se refugiaron en la UNAN. ¡Corré al paraninfo!","Defiende la entrada y recupera la cura.",[2,3,1,3,2,4]],
	["Cuando vuelva la luz",5,"Ya tenés el suero. Cada disparo ahora cura. En el atrio de San Juan está el último difusor.","Cura a los infectados y activa el difusor.",[3,2,1,2,3,4,2]]
]
static func area(row):
	var a=F.area(row[0],T.W,620)
	var cast=[T.actor(0,180),T.actor(12,2625),T.actor(7,335,492),T.actor(9,63,553),T.actor(8,1120,494),T.actor(7,1775,491),T.actor(9,2095,530),T.actor(11,930),T.actor(10,1510),T.actor(11,1980)]
	for i in row[4].size():
		cast.append(T.actor(row[4][i],720+1570*i/maxi(1,row[4].size()-1)))
	if row[1]==0: cast.append(T.actor(5,1840,489))
	if row[1]==4: cast.append(T.actor(6,2400,493))
	a.set={"sky":row[1],"intro":row[2],"goal":row[3],"cure":row[1]==5,"cast":cast}
	return a

static func create(demo=true):
	var d=F.create("León · Ceniza y luz" if demo else "Mi aventura")
	d.assets={}
	d.graphics.width=1100
	d.graphics.height=620
	d.genre="Acción lateral"
	d.tableau=1
	if demo: d.id="8d3f09bc7f8e4dfa"
	if demo: d.closing="Bien hecho, soldado. Has salvado el mundo.    •    Idea: Noel López    /    Creación: Noel López + ChatGPT"
	d.author="Noel López" if demo else ""
	d.levels=[]
	if demo:
		for row in ROWS: d.levels.append(area(row))
	else: d.levels.append(area(["Primer encuentro",0,"El viaje empieza aquí.","Alcanza la baliza.",[1]]))
	return d

# Small deterministic Spanish builder. Reject unsupported instructions.
static func parse(line):
	var s=line.to_lower().replace("á","a").replace("ó","o").replace("í","i").strip_edges()
	var kinds={"zombi":1,"errante":1,"corredor":2,"escupidor":3,"jefe":4,"coloso":4,"casa":5,"iglesia":6,"farol":7,"auto":8,"veranera":9,"botiquin":10,"bateria":11}
	var plan=[]
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(s)
	for clause in s.replace(" y ",",").split(",",false):
		var words=clause.strip_edges().split(" ",false)
		if not words.size(): return []
		var n=int(words[0]) if words[0].is_valid_int() else 1
		var which=-1
		for word in words:
			for key in kinds:
				if word in [key,key+"s",key+"es",key+"a",key+"as"]: which=kinds[key]
		if which<0 or n<1 or n>12 or plan.size()+n>32: return []
		for i in n:
			var p=T.actor(which,rng.randi_range(560,2460),490 if which in [5,6,7,8] else T.FLOOR_Y)
			if "rapido" in clause: p.speed=175
			if "grande" in clause: p.scale=1.35
			plan.append(p)
	return plan
