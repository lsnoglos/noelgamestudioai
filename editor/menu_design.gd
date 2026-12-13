extends Control
var app
var drag=false
var center=Vector2.ZERO

func _gui_input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed: drag=Rect2(center-Vector2(156,110),Vector2(312,220)).has_point(e.position)
		elif drag:
			drag=false
			var d=app.db.data.duplicate(true)
			d.menu.x=clampf(center.x/size.x,.22,.78)
			d.menu.y=clampf(center.y/size.y,.23,.77)
			app.commit(d,"Anclaje de menú",false)
	if drag and e is InputEventMouseMotion:
		center=e.position.clamp(Vector2(156,110),size-Vector2(156,110))
		queue_redraw()

func _draw():
	var d=app.db.data
	if not drag: center=Vector2(d.menu.x,d.menu.y)*size
	draw_rect(Rect2(Vector2.ZERO,size),Color("253e42"))
	var font=ThemeDB.fallback_font
	draw_string(font,Vector2(22,32),"Arrastra el menú para cambiar su anclaje",0,-1,15)
	draw_rect(Rect2(center-Vector2(156,110),Vector2(312,220)),Color("10202b"))
	draw_string(font,center+Vector2(-137,-58),d.name,0,274,22)
	draw_string(font,center+Vector2(-137,-22),d.goal,0,274,14)
	draw_string(font,center+Vector2(-137,16),d.difficulties[0].name,0,274,16)
	draw_rect(Rect2(center+Vector2(-136,35),Vector2(272,46)),Color(d.menu.accent))
	draw_string(font,center+Vector2(-128,65),d.menu.play,1,256,16,Color("0a1723"))
