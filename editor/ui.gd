extends RefCounted
const ACCENT=Color("68e5bd")
const DIM=Color("9daebf")
const INK=Color("e3ecf3")
static func box(color,r=7,pad=8):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(color)
	s.set_corner_radius_all(r)
	s.set_content_margin_all(pad)
	return s

static func theme():
	var t=Theme.new()
	t.default_font_size=14
	for type in ["Button","OptionButton","LineEdit","TextEdit","PopupMenu","Label","CheckButton","TabBar","Tree"]:
		t.set_color("font_color",type,INK)
		t.set_color("font_hover_color",type,Color.WHITE)
		t.set_color("font_pressed_color",type,ACCENT)
		t.set_color("font_disabled_color",type,Color("607180"))
		t.set_color("font_placeholder_color",type,DIM)
		t.set_stylebox("normal",type,box("243142"))
		t.set_stylebox("hover",type,box("30435a"))
		t.set_stylebox("pressed",type,box("295448"))
		t.set_stylebox("focus",type,StyleBoxEmpty.new())
	t.set_stylebox("normal","Label",StyleBoxEmpty.new())
	t.set_stylebox("normal","LineEdit",box("101923"))
	t.set_stylebox("normal","TextEdit",box("101923"))
	t.set_stylebox("panel","PanelContainer",box("18222f",9,12))
	t.set_stylebox("panel","PopupMenu",box("202e40",8,4))
	t.set_stylebox("panel","PopupPanel",box("202e40",8,10))
	for type in ["VBoxContainer","HBoxContainer"]: t.set_constant("separation",type,7)
	return t

static func stretch(c,both=false):
	c.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if both: c.size_flags_vertical=Control.SIZE_EXPAND_FILL
	return c

static func clear(c):
	for child in c.get_children():
		c.remove_child(child)
		child.queue_free()

static func label(parent,txt,px=14,col=INK,wrap=false):
	var l=Label.new()
	l.text=str(txt)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",col)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if wrap: l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

static func action(parent,txt,fn,featured=false):
	var b=Button.new()
	b.text=txt
	b.focus_mode=Control.FOCUS_NONE
	if featured:
		b.add_theme_stylebox_override("normal",box("65ddb5"))
		b.add_theme_stylebox_override("hover",box("8aeccb"))
		b.add_theme_color_override("font_color",Color("092925"))
		b.add_theme_color_override("font_hover_color",Color("092925"))
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

static func row(parent):
	var h=HBoxContainer.new()
	parent.add_child(h)
	return h

static func column(parent):
	var v=VBoxContainer.new()
	parent.add_child(v)
	return v

static func field(parent,txt,fn):
	var l=LineEdit.new()
	l.text=str(txt)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	l.text_submitted.connect(func(_s): l.release_focus())
	l.focus_exited.connect(func():
		if is_instance_valid(l) and l.text!=str(txt): fn.call(l.text))
	parent.add_child(l)
	return l

static func number(parent,title,value,lo,hi,step,fn):
	var h=row(parent)
	stretch(label(h,title,14,DIM))
	var n=SpinBox.new()
	n.min_value=lo
	n.max_value=hi
	n.step=step
	n.value=value
	n.custom_minimum_size.x=113
	n.value_changed.connect(fn)
	h.add_child(n)
	return n

static func choice(parent,items,current,fn):
	var b=OptionButton.new()
	b.fit_to_longest_item=false
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x=100
	b.clip_text=true
	for value in items: b.add_item(str(value))
	b.select(items.find(current))
	b.item_selected.connect(func(i): fn.call(items[i]))
	parent.add_child(b)
	return b

static func check(parent,title,value,fn):
	var b=CheckButton.new()
	b.text=title
	b.button_pressed=value
	b.toggled.connect(fn)
	parent.add_child(b)
	return b

static func section(parent,txt):
	var l=label(parent,txt.to_upper(),12,ACCENT)
	l.custom_minimum_size.y=25
	return l

static func scroll_panel(parent,w):
	var panel=PanelContainer.new()
	panel.custom_minimum_size.x=w
	parent.add_child(panel)
	var scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	return stretch(column(scroll))
