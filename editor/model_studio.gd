extends RefCounted
const V=preload("res://runtime/validate.gd")
const UI=preload("res://editor/ui.gd")
const Geometry=preload("res://editor/model_geometry.gd")
const TYPES=["Clásico","Deportivo","Hotel","Torre","Casa","Árbol","Pino","Montaña","Volcán","Farola","Señal","Banco","Carretera","Acera"]
const COLORS=["#2093b0","#c92732","#b9684c","#43647d","#ceb882","#719c33","#417947","#596342","#513d37","#abaeb0","#cb2929","#8d613a","#edbb29","#eeeeee"]
const DEFAULT={"kind":"Casa","floors":2,"color":"#ceb882","scale":1.0,"bend":35,"high":true}
var current=DEFAULT.duplicate()
const Arsenal=preload("res://runtime/arsenal.gd")
var selected_design=0
var brick=Geometry.wall()

static func valid(r):
	if r is Dictionary and r.get("kind")==Geometry.KIND: return Geometry.valid(r)
	if not r is Dictionary or r.size()!=DEFAULT.size() or not r.has_all(DEFAULT.keys()): return false
	return r.kind in TYPES and r.high is bool and V.finite(r.scale,.25,3) and V.finite(r.bend,-90,90) and V.finite(r.floors,1,3 if r.kind=="Casa" else 12) and int(r.floors)==r.floors and r.color is String and r.color.length()==7 and r.color.begins_with("#") and r.color.substr(1).is_valid_hex_number(false)

static func compact(prompt=""):
	# Keep legacy recipes for simple, explicitly named objects; use composition for everything else.
	var allowed=TYPES.duplicate()
	if not prompt.is_empty():
		var q=prompt.to_lower()
		var matches=[]
		for kind in TYPES:
			if RegEx.create_from_string("(?<![\\p{L}])"+kind.to_lower()+"(?![\\p{L}])").search(q): matches.append(kind)
		if matches.size()!=1 or ["muro","pared","ladrillo","escalera","puerta","ventana","plataforma","base militar","contenedor","barrera","compuesto","combina","primitiva","cilindro","esfera","caja","tubería","columna","puente","arco","hueco","cerca","arma","robot"].any(func(word):return word in q): return Geometry.compact(prompt)
		allowed=matches
	var props={"kind":{"enum":allowed},"color":{"type":"string","pattern":"^#[0-9a-fA-F]{6}$"},"floors":{"type":"integer","minimum":1,"maximum":12},"scale":{"type":"number","minimum":.25,"maximum":3},"bend":{"type":"number","minimum":-90,"maximum":90},"high":{"type":"boolean"}}
	return {"schema":{"type":"object","properties":props,"required":props.keys(),"additionalProperties":false},"guide":"model.generate. Elige un GLB de Blender para la biblioteca. Tipos disponibles "+JSON.stringify(allowed)+". Casa admite 1 a 3 plantas. Usa escala 1, bend 0 grados, floors 1, high true salvo petición distinta y color hexadecimal #RRGGBB. Solo datos JSON.","decode":func(r): return {"ops":[{"tool":"model.generate","recipe":r}]}}

static func matches_request(r,prompt):
	if not valid(r): return false
	var design=Arsenal.exact(prompt)
	if design: return r==design
	var schema=compact(prompt).schema.properties
	if not r.kind in schema.kind["enum"]: return false
	if r.kind==Geometry.KIND:
		var allowed=schema.parts.items.properties.shape["enum"]
		for part in r.parts:
			if not part.shape in allowed: return false
	return true

static func meta(r):
	if r.get("kind")==Geometry.KIND:
		return {"label":r.label,"tags":"Composición procedural PBR "+r.label,"role":r.role,"source":"Noel Model Studio · Blender","author":"Noel Game Studio AI","version":"3","license":"CC0-1.0","recipe":r.duplicate(true),"boxes":Geometry.boxes(r)}
	var role="árbol" if r.kind in ["Árbol","Pino"] else ("edificio" if r.kind in ["Hotel","Casa","Torre"] else "adorno")
	var tags=r.kind+" "+role+" PBR UV "+r.color
	if r.kind in ["Clásico","Deportivo"]: tags+=" automóvil tráfico vehículo conducible"
	return {"label":r.kind+" · "+r.color,"tags":tags,"role":role,"source":"Noel Model Studio · Blender","author":"Noel Game Studio AI","version":"2","license":"CC0-1.0","recipe":r.duplicate(true)}

static func binary(s):
	if OS.get_name()=="Windows": return s.base.path_join("blender/blender.exe")
	# Linux developers/CI may select a verified standalone Blender distribution.
	var configured=OS.get_environment("NOEL_BLENDER")
	return configured if configured.is_absolute_path() else "/usr/bin/blender"

func draw(p):
	var s=p.s
	p.section("Noel Model Studio")
	if not FileAccess.file_exists(binary(s)):
		p.text("Para crear variantes instala Blender 4.5 LTS. Los modelos incluidos funcionan sin él.")
		if OS.get_name()=="Windows": p.button("Instalar Blender",s.install.bind("Blender"),true)
	else: p.text("Blender disponible · generación local")
	var item=p.d.assets.get(p.asset_key,{})
	if valid(item.get("recipe")) and item.recipe.kind!=Geometry.KIND:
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
	p.section("Muro de ladrillos · dimensiones reales")
	var part=brick.parts[0]
	UI.number(p.body,"Ancho (m)",part.size[0],.1,40,.1,func(v):part.size[0]=v)
	UI.number(p.body,"Alto (m)",part.size[1],.1,20,.1,func(v):part.size[1]=v)
	UI.number(p.body,"Grosor (m)",part.size[2],.05,2,.01,func(v):part.size[2]=v)
	var brick_picker=ColorPickerButton.new()
	brick_picker.color=Color(part.color)
	brick_picker.edit_alpha=false
	brick_picker.custom_minimum_size.y=32
	brick_picker.color_changed.connect(func(v):part.color="#"+v.to_html(false))
	p.body.add_child(brick_picker)
	p.button("Crear muro GLB",func():s.generate_model(brick),true)
	if valid(item.get("recipe")) and item.recipe.kind==Geometry.KIND:
		p.button("Regenerar composición · "+item.label,func():s.generate_model(item.recipe))
	p.section("Biblioteca · diseños 3D")
	UI.choice(p.body,Arsenal.NAMES,Arsenal.NAMES[selected_design],func(value): selected_design=Arsenal.NAMES.find(value))
	p.button("Crear diseño GLB en Blender",func(): s.generate_model(Arsenal.recipe(selected_design)),true)
	p.section("Con Qwen · composición 3D")
	p.text("Describe el objeto, medidas y material. Combina piezas sin limitarte al catálogo. Las formas complejas tienen límites; revisa el plan antes de generar.")
	var description=TextEdit.new()
	description.placeholder_text="Muro de ladrillo rojo de 5 m de ancho y 2.5 m de alto"
	description.custom_minimum_size.y=80
	description.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	p.body.add_child(description)
	p.button("Generar plan de modelo",func():
		if description.text.strip_edges().is_empty(): return
		s.prompt="Genera con Blender "+description.text
		p.app.navigate("Asistente IA")
		s.ask(s.prompt),true)
	p.text("Ejemplo · Genera con Blender una torre azul de ocho plantas.")
	p.button("Describir modelo",func():
		s.prompt="Genera con Blender "
		p.app.navigate("Asistente IA"))
	p.feedback()
