extends Control
## Same normalized anchors and button radii as live gameplay.
const Pad=preload("res://runtime/controls.gd")
var app
var mock
var active=""

func _ready():
	clip_contents=true
	mock=Pad.new()
	mock.touch=true
	mock.config=app.db.data.touch.duplicate(true)
	if not mock.config.has("positions"): mock.config.positions={}
	add_child(mock)

func refresh():
	mock.config=app.db.data.touch.duplicate(true)
	if not mock.config.has("positions"): mock.config.positions={}
	mock.queue_redraw()

func _gui_input(e):
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			for k in mock.LAYOUT:
				if mock.action_at(k).distance_to(e.position)<=mock.radius()*1.2: active=k
		elif active and mock.config.positions.has(active):
			var d=app.db.data.duplicate(true)
			d.touch.positions=mock.config.positions.duplicate(true)
			app.commit(d,"Posición táctil · "+active,false)
		if not e.pressed: active=""
	if e is InputEventMouseMotion and active:
		var pt=e.position/size
		if mock.config.left: pt.x=1.0-pt.x
		var limit=Vector2.ONE*mock.radius()/size
		pt=pt.clamp(limit,Vector2.ONE-limit)
		mock.config.positions[active]=[pt.x,pt.y]
		mock.queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("213747"))
	draw_string(ThemeDB.fallback_font,Vector2(24,38),"Arrastra cada botón · las posiciones se guardan por proporción",0,size.x-48,15)
	draw_string(ThemeDB.fallback_font,size*.5-Vector2(105,0),"Zona de cámara",0,210,17,Color("91b1c5"))
