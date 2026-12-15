extends Control
signal action(name:String)
var card:PanelContainer
var status:Label
var hint:Label
var diff:OptionButton
var pad
var ui:Dictionary
var body:VBoxContainer
var shade:ColorRect
var choice=1
var media_root=""
var widgets=preload("res://runtime/widgets.gd").new()
var backdrop=preload("res://runtime/widgets.gd").new()

func skin(color,radius=9):
	var style=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(14)
	return style

func label(parent,txt,px):
	var l=Label.new()
	l.text=txt
	l.add_theme_font_size_override("font_size",px)
	parent.add_child(l)
	return l

func button(txt,job):
	var b=Button.new()
	b.text=txt
	b.custom_minimum_size.y=42
	var accent=Color(ui.menu.accent)
	b.add_theme_stylebox_override("normal",skin(accent))
	b.add_theme_stylebox_override("hover",skin(accent.lightened(.18)))
	b.add_theme_color_override("font_color",Color("10212c"))
	b.add_theme_color_override("font_hover_color",Color("10212c"))
	b.pressed.connect(func():
		if job=="start": choice=diff.selected
		action.emit(job))
	body.add_child(b)

func _ready():
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	status=label(self,"",17)
	status.position=Vector2(18,16)
	status.add_theme_stylebox_override("normal",skin(Color(.04,.09,.13,.86)))
	hint=label(self,"",18)
	hint.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	hint.grow_horizontal=GROW_DIRECTION_BOTH
	hint.grow_vertical=GROW_DIRECTION_BEGIN
	hint.offset_bottom=-30
	hint.add_theme_stylebox_override("normal",skin(Color(.04,.09,.13,.87)))
	pad=preload("res://runtime/controls.gd").new()
	pad.config=ui.touch
	pad.keys=ui.keys
	pad.command.connect(func(k): action.emit(k))
	pad.touch=OS.has_feature("mobile")
	add_child(pad)
	shade=ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.color=Color(.01,.04,.08,.42)
	add_child(backdrop)
	card=PanelContainer.new()
	add_child(card)
	card.add_theme_stylebox_override("panel",skin(Color(.045,.085,.12,.96),18))
	card.grow_horizontal=GROW_DIRECTION_BOTH
	card.grow_vertical=GROW_DIRECTION_BOTH
	card.anchor_left=ui.menu.x
	card.anchor_right=ui.menu.x
	card.anchor_top=ui.menu.y
	card.anchor_bottom=ui.menu.y
	body=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	card.add_child(body)
	resized.connect(center_card)
	card.resized.connect(center_card)
	add_child(widgets)

func screen(mode,score):
	if ui.menu.get("items"):
		backdrop.build(ui,media_root,mode,Callable(),true)
		widgets.build(ui,media_root,mode,func(job):action.emit(job))
		widgets.update_metrics({"Puntos":score})
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	pad.reset()
	pad.visible=mode=="play"
	status.visible=pad.visible
	hint.visible=false
	shade.visible=not pad.visible
	card.visible=shade.visible
	if not card.visible: return
	var title={"menu":ui.name,"paused":"Pausa","win":ui.menu.win,"lose":ui.menu.lose}[mode]
	label(body,ui.genre.to_upper(),12).modulate=Color(ui.menu.accent)
	label(body,title,32)
	var line=label(body,ui.goal if mode=="menu" else "Puntuación    "+str(score),17)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x=350
	if mode=="menu":
		diff=OptionButton.new()
		for level in ui.difficulties: diff.add_item(level.name)
		diff.select(clampi(choice,0,ui.difficulties.size()-1))
		body.add_child(diff)
		button(ui.menu.play,"start")
		if not OS.has_feature("web") and not ui.has("racing") and preload("res://runtime/lan_config.gd").enabled(ui): button("Multijugador LAN","lan/open")
	elif mode=="paused":
		button("Continuar","resume")
		button("Reiniciar","restart")
	elif ui.get("mode")=="2D":
		if mode=="win": button("Continuar · siguiente ronda","again")
		else: button("Volver a jugar","restart")
	if mode!="menu": button("Menú principal","menu")
	card.reset_size()
	center_card.call_deferred()

func center_card():
	if not is_instance_valid(card): return
	var target=Vector2(ui.menu.x,ui.menu.y)*size-card.size*.5
	card.position=target.clamp(Vector2.ZERO,(size-card.size).max(Vector2.ZERO))
