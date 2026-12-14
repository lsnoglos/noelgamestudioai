extends ItemList
const UI=preload("res://editor/ui.gd")
var app

func setup(host):
	app=host
	custom_minimum_size.y=102
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	item_selected.connect(func(row):choose(row))
	item_activated.connect(func(_row):app.navigate("Capas"))
	add_theme_font_size_override("font_size",13)
	add_theme_constant_override("v_separation",2)

func refresh():
	var scroll=get_v_scroll_bar().value
	clear()
	var a=app.area()
	for i in range(a.layers.size()-1,-1,-1):
		var layer=a.layers[i]
		var label=("● " if layer.visible else "○ ")+("▣ " if layer.locked else "  ")
		if layer.get("group",""): label+="▸ "+layer.group+"  /  "
		add_item(label+layer.name)
		set_item_metadata(item_count-1,i)
		set_item_tooltip(item_count-1,"Arrastra para reordenar · doble clic para editar")
	select(item_count-1-app.stage.active_layer)
	get_v_scroll_bar().value=scroll
	ensure_current_is_visible.call_deferred()

func choose(row):
	app.stage.active_layer=get_item_metadata(row)
	app.stage.manual_layer=true
	app.stage.queue_redraw()
	if app.page=="Capas": app.panel.draw()
	else: app.message("Capa activa · "+app.area().layers[app.stage.active_layer].name+" · Doble clic para propiedades")

func _get_drag_data(at):
	var row=get_item_at_position(at,true)
	if row<0: return null
	var ghost=Label.new()
	ghost.text=get_item_text(row)
	ghost.add_theme_stylebox_override("normal",UI.box("295448"))
	set_drag_preview(ghost)
	return {"layer_index":get_item_metadata(row)}

func _can_drop_data(at,data):
	return data is Dictionary and data.has("layer_index") and get_item_at_position(at,true)>=0

func _drop_data(at,data):
	app.stage.active_layer=data.layer_index
	app.stage.manual_layer=true
	app.panel.options2.change("move",get_item_metadata(get_item_at_position(at,true))-data.layer_index)
