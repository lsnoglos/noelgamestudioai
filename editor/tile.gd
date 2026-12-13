extends Button
var resource_key=""
func _get_drag_data(_at):
	var preview=Label.new()
	preview.text=" +  "+text+" "
	preview.add_theme_stylebox_override("normal",preload("res://editor/ui.gd").box("295448"))
	set_drag_preview(preview)
	return resource_key
