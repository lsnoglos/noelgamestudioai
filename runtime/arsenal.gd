extends RefCounted
# Pure recipes shared by the Blender exporter and the game.
const NAMES=["Tanqueta","Auto blindado","Auto carbonizado","Soldado","Caballero medieval","Zombi","Peón","Torre de ajedrez","Caballo de ajedrez","Alfil","Reina","Rey","Plasma","Electroshot","Botiquín","Munición","Comida","Pulverizador"]
const TAGS=["tanque orugas guerra militar cobertura","carro guerra militar patrulla","coche quemado accidente chatarra","humano militar aliado guardia","guerrero escudo espada","infectado escupida agarre mordida","ajedrez","fortaleza","corcel","ajedrez","ajedrez","ajedrez","arma quemadura","arma electricidad","salud mordida","balas recarga","salud alimento","cura antídoto"]
static func search(q):
	var result={}
	var words=[]
	var text=q.to_lower().replace("reyes","rey").replace("zombies","zombi")
	for sep in [",",".","¿","?",";",":","\n"]: text=text.replace(sep," ")
	for word in text.split(" ",false):
		words.append(word)
		words.append(word.trim_suffix("s"))
	for i in NAMES.size():
		for term in (NAMES[i].to_lower()+" "+TAGS[i]).split(" "):
			if term.length()>=3 and (term in words or term.trim_suffix("s") in words):
				result[NAMES[i]]=TAGS[i]
				break
	return result

static func recipe(i):
	var r={"kind":"Composición","role":"sólido" if i<3 else "adorno","label":NAMES[i],"parts":[]}
	var add=func(shape,pos,dims,color,n=1,step=[0,0,0],mat="metal"):
		r.parts.append({"shape":shape,"at":pos,"size":dims,"color":"#"+color,"material":mat,"copies":n,"step":step})
	var dark="222831"
	var gold="dfaa54"
	var green="647357"
	var ivory="ebd8b1"
	if i<3:
		var paint=[green,"987858","353338"][i]
		add.call("box",[0,.47,0],[2,.68,3.9],paint)
		add.call("box",[0,1.15,.16],[1.72,.61,2.16],paint)
		add.call("box",[0,1.28,.15],[1.75,.34,2.2],dark)
		add.call("box",[-.75,.8,-1.97],[.36,.19,.08],gold,2,[1.5,0,0])
		for x in [-1,1]:
			add.call("sphere",[x,0,-1.24],[.56,.91,.92],dark,2,[0,0,2.48])
			if i==0: add.call("box",[x,.06,0],[.53,.84,3.87],dark)
		if i!=2:
			add.call("cylinder",[0,1.76,0],[1.36,.44,1.36],paint)
			add.call("box",[0,1.91,-1.36],[.17,.18,2.4],dark)
			add.call("box",[0,1.86,-2.49],[.24,.27,.36],paint)
	elif i<6:
		var suit=[green,"7c899a","793e48"][i-3]
		add.call("box",[-.15,0,0],[.23,.8,.28],dark,2,[.3,0,0])
		add.call("box",[0,.73,0],[.63,.72,.37],suit)
		add.call("sphere",[0,1.42,0],[.45,.48,.44],green if i==5 else ivory)
		add.call("box",[-.4,1.13,-.3],[.17,.22,.86],suit,2,[.8,0,0])
		add.call("box",[-.1,1.67,-.213],[.08,.055,.06],"ff4422" if i==5 else dark,2,[.2,0,0])
		if i!=5: add.call("sphere",[0,1.71,0],[.53,.31,.55],suit)
		if i==3: add.call("box",[.37,1.26,-.73],[.14,.15,.8],dark)
		if i==4:
			add.call("box",[.4,.95,-.74],[.09,1.37,.09],ivory)
			add.call("box",[-.39,.67,-.79],[.63,.91,.14],gold)
			add.call("box",[-.39,.71,-.87],[.1,.82,.06],dark)
	elif i<12:
		add.call("cylinder",[0,0,0],[.83,.15,.83],dark)
		add.call("cylinder",[0,.15,0],[.73,.1,.73],gold)
		add.call("cone",[0,.25,0],[.62,.95,.62],ivory)
		add.call("cylinder",[0,.78,0],[.46,.12,.46],gold)
		match i:
			6: add.call("sphere",[0,.85,0],[.44,.44,.44],ivory)
			7:
				add.call("cylinder",[0,.26,0],[.55,.85,.55],ivory)
				for z in [-.18,.18]: add.call("box",[-.18,1.1,z],[.17,.23,.17],ivory,2,[.36,0,0])
			8:
				add.call("box",[0,.84,0],[.33,.68,.39],ivory)
				add.call("box",[0,1.23,-.25],[.33,.23,.46],ivory)
				add.call("cone",[-.1,1.52,0],[.11,.18,.12],ivory,2,[.2,0,0])
			9: add.call("cone",[0,.89,0],[.49,.78,.49],ivory)
			10:
				add.call("cylinder",[0,.89,0],[.55,.42,.55],ivory)
				add.call("cone",[-.2,1.31,0],[.17,.32,.16],gold,3,[.2,0,0])
			11:
				add.call("box",[0,.91,0],[.14,.92,.14],gold)
				add.call("box",[0,1.49,0],[.57,.14,.14],gold)
	elif i<14:
		add.call("box",[0,.31,0],[.23,.28,.86],dark)
		add.call("box",[0,0,.16],[.14,.33,.21],dark)
		add.call("box",[-.11,.39,-.36],[.07,.13,.78],["ff792c","32ebfa"][i-12],2,[.22,0,0],"energy")
	elif i==17:
		add.call("cylinder",[0,0,0],[2.4,1,2.4],dark)
		add.call("cylinder",[0,1,0],[1.45,3,1.45],"38ffd3",1,[0,0,0],"energy")
		add.call("cylinder",[0,4,0],[2,.5,2],gold)
	else:
		add.call("box",[0,0,0],[.8,.54,.6],["e14336",green,"cc8629"][i-14])
		add.call("box",[0,.23,-.31],[.58,.1,.06],ivory)
		if i==14: add.call("box",[0,.06,-.32],[.1,.43,.06],ivory)
	return r

static func exact(prompt):
	var text=prompt.strip_edges().to_lower().trim_suffix(".")
	if not text.begins_with("genera con blender "): return {}
	text=text.trim_prefix("genera con blender ").trim_prefix("una ").trim_prefix("un ")
	for i in NAMES.size():
		if text==NAMES[i].to_lower(): return recipe(i)
	return {}
