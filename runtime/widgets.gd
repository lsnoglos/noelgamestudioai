extends Control
## The designer and the game render the same normalized elements.
const V=preload("res://runtime/validate.gd")
const Library=preload("res://runtime/library.gd")
const TYPES=["Texto","Botón","Imagen","Fondo","Panel","Indicador"]
const FONTS=["Sans","Serif","Monoespaciada"]
const SCREENS=["menu","play","paused","win","lose"]
const COMMANDS=["start","pause","restart","menu","jump","inventory"]
const METRICS=["Puntos","Salud","Vidas","Dinero","Velocidad","Distancia","Nivel"]
var elements={}
var indicators={}
var textures={}
var editing=false
var mode=""
var host

# Native Racing main menu. Stable action IDs keep gameplay and touch input intact.
static func race_defaults(d):
	return {"lan/open":["Multijugador LAN",61,326,278,47,true],"new":[d.menu.play,31,437,338,47,true],"continue":["Continuar",31,495,164,44,false],"tracks":["Circuitos",205,495,164,44,false],"garage":["Taller",31,550,164,44,false],"settings":["Controles",205,550,164,44,false],"exit":["Salir",31,605,338,42,false]}

static func race_buttons(d):
	var result=race_defaults(d)
	for key in d.menu.get("race_buttons",{}):
		if result.has(key): result[key]=d.menu.race_buttons[key].duplicate()
	return result

static func validate_race_buttons(d):
	var custom=d.menu.get("race_buttons",{})
	if not custom is Dictionary or custom.size()>7: return false
	if not d.has("racing"): return custom.is_empty()
	var defaults=race_defaults(d)
	for key in custom:
		var b=custom[key]
		if not defaults.has(key) or not b is Array or b.size()!=6: return false
		if not b[0] is String or b[0].strip_edges().is_empty() or b[0].length()>80 or not b[5] is bool: return false
		if not V.finite(b[1],0,380) or not V.finite(b[2],0,680) or not V.finite(b[3],20,400) or not V.finite(b[4],24,720): return false
		if b[1]+b[3]>400 or b[2]+b[4]>720: return false
	return true

static func validate(d):
	if not validate_race_buttons(d): return "Botones de inicio Racing inválidos"
	var pictures=d.menu.get("pictures",{})
	var list=d.menu.get("items",[])
	if not pictures is Dictionary or pictures.size()>64 or not list is Array or list.size()>100: return "Demasiados elementos de interfaz"
	for k in pictures:
		var e=pictures[k]
		if not k is String or not e is Dictionary or not V.string_keys(e,["label","file","sha256","license"]) or e.get("local")!=true or not e.sha256.is_valid_hex_number(false) or e.sha256.length()!=64 or e.file!=e.sha256+".png": return "Imagen de menú inválida"
	for e in list:
		if not e is Dictionary or not V.string_keys(e,["text","picture","color","fill","end","border"],320): return "Texto de menú inválido"
		if not e.get("type") in TYPES or not e.get("font") in FONTS or not e.get("screen") in SCREENS or not e.get("command") in COMMANDS or not e.get("metric") in METRICS: return "Acción o pantalla de menú inválida"
		if e.picture and not e.picture in pictures: return "Imagen de menú ausente"
		for k in ["color","fill","end","border"]:
			if not e[k].is_valid_html_color(): return "Color de menú inválido"
		for k in ["x","y","w","h","alpha"]:
			if not V.finite(e.get(k),0,1): return "Posición de menú inválida"
		if not V.finite(e.get("px"),8,120) or not V.finite(e.get("stroke"),0,15): return "Dimensión de menú inválida"
		for k in ["shadow","raised","gradient"]:
			if not e.get(k) is bool: return "Estilo de menú inválido"
	return ""

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true

func picture(e,folder):
	if e.file in textures: return textures[e.file]
	var bytes=FileAccess.get_file_as_bytes(Library.resolve(e,folder))
	if bytes.size()<24 or bytes.slice(16,20).hex_encode().hex_to_int()>4096 or bytes.slice(20,24).hex_encode().hex_to_int()>4096: return null
	var img=Image.new()
	if img.load_png_from_buffer(bytes)!=OK: return null
	textures[e.file]=ImageTexture.create_from_image(img)
	return textures[e.file]

func build(d,folder,screen,callback=Callable(),background=false):
	mode=screen
	for c in get_children():
		remove_child(c)
		c.queue_free()
	elements={}
	indicators={}
	var items=d.menu.get("items",[])
	for i in items.size():
		var e=items[i]
		if e.screen!=mode or (callback.is_valid() or background) and (e.type=="Fondo")!=background: continue
		var holder=Control.new()
		holder.mouse_filter=MOUSE_FILTER_IGNORE
		add_child(holder)
		elements[i]=holder
		var x=clampf(e.x-e.w*.5,0,1-e.w)
		var y=clampf(e.y-e.h*.5,0,1-e.h)
		holder.anchor_left=x
		holder.anchor_top=y
		holder.anchor_right=x+e.w
		holder.anchor_bottom=y+e.h
		holder.modulate.a=e.alpha
		var style=StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.bg_color=Color(e.fill) if e.type not in ["Texto","Imagen"] else Color.TRANSPARENT
		style.border_color=Color(e.border)
		style.set_border_width_all(int(e.stroke))
		if e.shadow:
			style.shadow_color=Color(0,0,0,.47)
			style.shadow_size=6
			style.shadow_offset=Vector2(1,3)
		if e.raised:
			style.border_width_bottom=5
			style.border_width_top=2
		var panel=Panel.new()
		attach(holder,panel)
		panel.add_theme_stylebox_override("panel",style)
		if e.gradient or e.picture:
			var img=TextureRect.new()
			img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
			attach(holder,img)
			if e.picture: img.texture=picture(d.menu.pictures[e.picture],folder)
			else:
				var texture=GradientTexture2D.new()
				texture.gradient=Gradient.new()
				texture.gradient.colors=PackedColorArray([Color(e.fill),Color(e.end)])
				texture.fill_to=Vector2(0,1)
				img.texture=texture
				img.stretch_mode=TextureRect.STRETCH_SCALE
			for edge in [SIDE_TOP,SIDE_LEFT,SIDE_BOTTOM,SIDE_RIGHT]: img.set_offset(edge,style.get_border_width(edge)*(1 if edge in [SIDE_LEFT,SIDE_TOP] else -1))
		if e.type in ["Texto","Indicador","Botón"]:
			var text=Label.new()
			attach(holder,text)
			text.clip_text=true
			text.text=e.text
			text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
			text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			var system_font=SystemFont.new()
			system_font.font_names=PackedStringArray({"Sans":["Arial","DejaVu Sans"],"Serif":["Georgia","DejaVu Serif"],"Monoespaciada":["Consolas","DejaVu Sans Mono"]}[e.font])
			text.add_theme_font_override("font",system_font)
			text.add_theme_font_size_override("font_size",int(e.px))
			text.add_theme_color_override("font_color",Color(e.color))
			if e.shadow: text.add_theme_color_override("font_shadow_color",Color.BLACK)
			if e.type=="Indicador": indicators[i]=[text,e.metric,e.text]
		if e.type=="Botón" and callback.is_valid():
			var hit=Button.new()
			attach(holder,hit)
			hit.flat=true
			hit.mouse_filter=MOUSE_FILTER_STOP
			hit.pressed.connect(callback.bind(e.command))

func attach(parent,node):
	parent.add_child(node)
	node.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	node.mouse_filter=MOUSE_FILTER_IGNORE

func update_metrics(values):
	for row in indicators.values(): row[0].text=row[2]+" "+str(values.get(row[1],0))
