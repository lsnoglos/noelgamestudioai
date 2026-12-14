extends RefCounted
const V=preload("res://runtime/validate.gd")
const UI=preload("res://editor/ui.gd")
const TYPES=["Clásico","Deportivo","Hotel","Torre","Casa","Árbol","Pino","Montaña","Volcán","Farola","Señal","Banco","Carretera","Acera"]
const COLORS=["#2093b0","#c92732","#b9684c","#43647d","#ceb882","#719c33","#417947","#596342","#513d37","#abaeb0","#cb2929","#8d613a","#edbb29","#eeeeee"]
const DEFAULT={"kind":"Casa","floors":2,"color":"#ceb882","scale":1.0,"bend":35,"high":true}
var current=DEFAULT.duplicate()

static func valid(r):
	if not r is Dictionary or r.size()!=DEFAULT.size() or not r.has_all(DEFAULT.keys()): return false
	return r.kind in TYPES and r.high is bool and V.finite(r.scale,.25,3) and V.finite(r.bend,-90,90) and V.finite(r.floors,1,3 if r.kind=="Casa" else 12) and int(r.floors)==r.floors and r.color is String and r.color.length()==7 and r.color.begins_with("#") and r.color.substr(1).is_valid_hex_number(false)

static func compact():
	var props={"kind":{"enum":TYPES},"color":{"type":"string","pattern":"^#[0-9a-fA-F]{6}$"},"floors":{"type":"integer","minimum":1,"maximum":12},"scale":{"type":"number","minimum":.25,"maximum":3},"bend":{"type":"number","minimum":-90,"maximum":90},"high":{"type":"boolean"}}
	return {"schema":{"type":"object","properties":props,"required":props.keys(),"additionalProperties":false},"guide":"model.generate. Elige un GLB de Blender para la biblioteca. Tipos disponibles "+JSON.stringify(TYPES)+". Casa admite 1 a 3 plantas. Usa escala 1, bend 0 grados, floors 1, high true salvo petición distinta y color hexadecimal #RRGGBB. Solo datos JSON.","decode":func(r): return {"ops":[{"tool":"model.generate","recipe":r}]}}

static func meta(r):
	var role="árbol" if r.kind in ["Árbol","Pino"] else ("edificio" if r.kind in ["Hotel","Casa","Torre"] else "adorno")
	var tags=r.kind+" "+role+" PBR UV "+r.color
	if r.kind in ["Clásico","Deportivo"]: tags+=" automóvil tráfico vehículo conducible"
	return {"label":r.kind+" · "+r.color,"tags":tags,"role":role,"source":"Noel Model Studio · Blender","author":"Noel Game Studio AI","version":"2","license":"CC0-1.0","recipe":r.duplicate(true)}

static func binary(s):
	return s.base.path_join("blender/blender.exe") if OS.get_name()=="Windows" else "/usr/bin/blender"

func draw(p):
	var s=p.s
	p.section("Noel Model Studio")
	if not FileAccess.file_exists(binary(s)):
		p.text("Para crear variantes instala Blender 4.5 LTS. Los modelos incluidos funcionan sin él.")
		if OS.get_name()=="Windows": p.button("Instalar Blender",s.install.bind("Blender"),true)
	else: p.text("Blender disponible · generación local")
	var item=p.d.assets.get(p.asset_key,{})
	if valid(item.get("recipe")):
		p.button("Editar receta · "+item.label,func():
			current=item.recipe.duplicate(true)
			p.draw())
	UI.choice(p.body,TYPES,current.kind,func(v):
		current.kind=v
		current.color=COLORS[TYPES.find(v)]
		current.floors=2 if v=="Casa" else 6
		p.draw())
	var picker=ColorPickerButton.new()
	picker.color=Color(current.color)
	picker.edit_alpha=false
	picker.custom_minimum_size.y=32
	picker.color_changed.connect(func(v):current.color="#"+v.to_html(false))
	p.body.add_child(picker)
	if current.kind in ["Hotel","Torre","Casa"]: UI.number(p.body,"Plantas",current.floors,1,3 if current.kind=="Casa" else 12,1,func(v):current.floors=v)
	if current.kind in ["Acera","Carretera"]: UI.number(p.body,"Curva °",current.bend,-90,90,1,func(v):current.bend=v)
	UI.number(p.body,"Escala",current.scale,.25,3,.05,func(v):current.scale=v)
	UI.check(p.body,"Detalle alto",current.high,func(v):current.high=v)
	p.button("Crear GLB en la biblioteca",func():s.generate_model(current),true)
	p.button("Cancelar",s.cancel)
	p.section("Con Qwen")
	p.text("Ejemplo · Genera con Blender una torre azul de ocho plantas.")
	p.button("Describir modelo",func():
		s.prompt="Genera con Blender "
		p.app.navigate("Asistente IA"))
	p.feedback()
