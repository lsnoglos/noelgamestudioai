extends ConfirmationDialog
## Reuses the sprite studio's canvas and tools, with a single layer per joint.
const U=preload("res://editor/ui.gd")
var source
var tool="Pincel"
var brush
var ink
var canvas
func image(): return source
func composite(): return source

func show_pad(parent,idx,slot):
	parent.add_child(self)
	title="Dibujar  /  "+preload("res://runtime/tableau.gd").PARTS[slot]
	ok_button_text="Aplicar al personaje"
	cancel_button_text="Cancelar"
	var box=U.column(self)
	var row=U.row(box)
	ink=ColorPickerButton.new()
	ink.color=Color("eab169")
	ink.custom_minimum_size.x=47
	row.add_child(ink)
	U.choice(row,["Pincel","Borrar","Rellenar","Muestra"],tool,func(v): tool=v)
	brush=U.number(row,"Grosor",2,1,12,1,func(_v):pass)
	source=Image.create([64,48,29,31][slot],[64,64,80,80][slot],false,Image.FORMAT_RGBA8)
	canvas=preload("res://editor/pixels.gd").new()
	canvas.studio=self
	U.stretch(canvas,true)
	box.add_child(canvas)
	U.label(box,"Perfil hacia la derecha. En brazos y piernas coloca la articulación a media altura.",13,U.DIM,true)
	canvas.redraw()
	confirmed.connect(func():
		if not source.get_used_rect().has_area():
			parent.notify_text("El dibujo estaba vacío. Se conservó la pieza anterior.")
			return
		var file="user://trazo-"+preload("res://runtime/model.gd").uid()+".png"
		if source.save_png(file)==OK:
			parent.attach(file,idx,slot)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(file)))
	visibility_changed.connect(func():
		if not visible: queue_free())
	popup_centered(Vector2i(484,542))
