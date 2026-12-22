extends RefCounted
## Editor factories, also available to the local agent. Nothing here ships in a game.
const M=preload("res://runtime/model.gd")
const V=preload("res://runtime/validate2.gd")
const NAMES=["Cielo","Montañas","Nubes","Ambiente","Vegetación","Suelo","Plataformas","Objetos","Enemigos","Jugador","Primer plano","Efectos","HUD"]

static func layer(title,p=1.0):
	return {"id":M.uid(),"name":title,"visible":true,"locked":false,"opacity":1.0,"parallax":p,"speed":0,"repeat":0}

static func area(title,w=4096,h=720,grid=32):
	var a={"name":title,"width":w,"height":h,"grid":grid,"camera":"Seguimiento","ground":"#a9def6","music":"ambiente","layers":[],"objects":[]}
	for i in NAMES.size():
		a.layers.append(layer(NAMES[i],[0,.15,.35,.45,.7][i] if i<5 else 1))
	for i in a.layers.size(): a.layers[i].slot=i
	return a

static func create(title,w=4096,h=720,grid=32):
	var d=M.create(title)
	d.mode="2D"
	d.style="Ilustración 2D"
	d.genre="Plataformas"
	d.goal="Llega a la salida"
	d.assets=M.read("res://assets/catalog2.json")
	d.assets.merge(M.read("res://assets/skies.json"))
	d.levels=[area("Área 1",w,h,grid)]
	d.rules=[M.rule("eliminar","puntos",100),M.rule("recoger","puntos",10),M.rule("salud","curar",25)]
	d.progression={"growth":.23,"cap":6}
	d.sounds={"salto":"salto","premio":"premio","pulso":"pulso","impacto":"impacto","daño":"daño","paso":"paso","cura":"cura"}
	d.tempo=148
	return d

static func preset(role):
	match role:
		"jugador": return {"speed":320,"run":470,"accel":2300,"jump":750,"gravity":1790,"jumps":1,"power":28,"interval":.23,"grace":.105,"buffer":.15}
		"patrulla","saltador","volador","perseguidor","tirador","jefe":
			var boss=role=="jefe"
			return {"hp":260 if boss else 36,"damage":32 if boss else 18,"speed":94 if boss else 62,"range":870 if boss else 550,"interval":1.45 if boss else 2.1,"patrol":144 if boss else 94,"phase":.5,"reward":1000 if boss else 0}
		"escudo": return {"duration":20,"hits":3}
		"vuelo","velocidad": return {"duration":9,"boost":1.35}
		"doble","pulso": return {"duration":0}
		"trampa": return {"damage":24}
		"moneda","salud": return {"extra":0}
		"vida": return {"count":1}
		"bloque": return {"reward":50}
		"móvil": return {"distance":100,"period":3.8,"vertical":0}
		"rebote": return {"jump":1080}
		"salida": return {"target":0,"keys":0}
	return {}

static func add(d,i,key,x,y,w=0,h=0):
	var a=d.levels[i]
	var e=d.assets[key]
	var params=e.get("defaults",preset(e.role)).duplicate()
	var o={"id":M.uid(),"asset":key,"label":e.label,"x":x,"y":y,"w":w if w else e.w,"h":h if h else e.h,"angle":0,"tint":"#ffffff","layer":a.layers[mini(int(e.layer),a.layers.size()-1)].id,"role":e.role,"locked":false,"hidden":false,"components":params}
	for l in a.layers:
		if l.get("slot",NAMES.find(l.name))==e.layer:
			o.layer=l.id
			break
	a.objects.append(o)
	return o

static func paint(d,i,key,x,y,count,dy=0,dx=64):
	for j in count: add(d,i,key,x+j*dx,y+j*dy)

static func backdrop(d,i,fort):
	var a=d.levels[i]
	var h=a.height
	if fort:
		a.ground="#312953"
		a.music="fortaleza"
		a.layers[3].opacity=.72
		for x in range(32,int(a.width),64):
			var n=posmod(x/64,11)
			var height=8 if n<4 else 5
			for j in height:
				if j==height-1 and n%2: continue
				var t=add(d,i,"window" if j==height-3 and n in [1,3,6] else "wall",x,h-64-64*j)
				t.tint="#f3b473" if t.asset=="window" else "#807598"
		for x in range(160,int(a.width),480):
			paint(d,i,"chain",x,24,4,64,0)
			add(d,i,"torch",x,278)
	else:
		for k in [["sky",720],["hills",660],["trees",504]]:
			var t=k[1]
			for x in range(t/2,int(a.width),t):
				add(d,i,k[0],x,h-t*.5,t+1,t)
		a.layers[2].speed=-9
		a.layers[2].repeat=a.width
		for x in range(160,int(a.width)-50,476):
			add(d,i,"cloud",x,86+posmod(x,93),142,85)
			add(d,i,"bird",x+50,195+posmod(x,160),36,36)
		for x in range(48,int(a.width),178):
			add(d,i,["bush","flower","leaves"][posmod(x,3)],x,h-151)

static func build(d,i,theme):
	var a=d.levels[i]
	var fort=theme=="Fortaleza"
	var y=a.height-112
	if theme!="Básico": backdrop(d,i,fort)
	for x in range(32,int(a.width),64):
		if theme!="Básico" and x>1024 and x<a.width-640 and (not fort or x<3300) and posmod(x,1728)<128: continue
		add(d,i,"stone" if fort else "grass",x,y+32)
		add(d,i,"bricks" if fort else "dirt",x,y+96)
	add(d,i,"yellow",108,y-44)
	for x in range(310,int(a.width)-480,660):
		if x not in [1630,2950]: paint(d,i,"platform" if not fort else "wood",x,y-156,3)
		paint(d,i,"coin",x,y-236,3)
		add(d,i,("fire" if fort else "slime"),x+228,y-32)
	add(d,i,"exit",a.width-96,y-32)

static func adventure():
	var d=create("Noel Adventure",4096)
	d.goal="La fortaleza perdida  ·  Cruza el bosque, consigue la llave y vence al Rey del eclipse."
	d.levels[0].name="Bosque de la aventura"
	d.levels.append(area("La fortaleza perdida",4608))
	build(d,0,"Bosque")
	build(d,1,"Fortaleza")
	d.levels[1].objects.pop_back()
	for row in [["coin",205,555],["coin",268,555],["chest",774,459],["frog",1190,576],["heart",1480,560],["flag",2048,576],["spring",2250,576],["boots",2480,558],["spikes",2770,576],["frog",3120,576],["heart",3750,560]]:
		add(d,0,row[0],row[1],row[2])
	for row in [["double",216,562],["shield",462,561],["saw",722,576],["bat",960,464],["life",1170,560],["magic",1330,565],["moving",1750,495],["sentinel",2022,576],["key",2240,564],["flag",2330,576],["door",2500,576],["arch",2500,512],["wings",2740,562],["bee",2960,462],["lava",3240,576],["moving",3510,515],["shield",3780,563],["boss",4320,515]]:
		var o=add(d,1,row[0],row[1],row[2])
		if o.role=="móvil": o.w=152
	for o in d.levels[1].objects:
		if o.role in ["volador","tirador","patrulla"]: o.components.hp=58
	return d

static func chess():
	var d=create("Ajedrez LR",640,640,80)
	d.chess={"palette":1,"level":5,"cpu":true}
	d.genre="Estrategia"
	d.goal="Jaque mate"
	d.rules=[]
	d.levels[0].name="Tablero"
	return d
