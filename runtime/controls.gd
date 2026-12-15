extends Control
## All coordinates are local to the game viewport. Each finger owns one action.
const LAYOUT={"fire":[.88,.72],"jump":[.76,.84],"sprint":[.89,.48],"pause":[.94,.09],"inventory":[.79,.1]}
var config:Dictionary
var keys:Dictionary
var held={}
var fingers={}
var joy=Vector2.ZERO
var origin=Vector2.ZERO
var look=Vector2.ZERO
var touch=false
var drag=false
var combat_mode=false
signal command(action:String)

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func action_at(k):
	var coords=config.get("positions",{}).get(k,LAYOUT.get(k,[.65,.1]))
	var p=Vector2(coords[0],coords[1])
	if config.left: p.x=1-p.x
	return p*size

func radius():
	return clampf(size.y*.063,22,58)*config["size"]

func toggle(k,on):
	if k=="" : return
	if on and not held.get(k,false): command.emit(k)
	held[k]=on

func feed(e):
	if e is InputEventKey and not e.echo:
		for k in keys:
			if e.keycode==OS.find_keycode_from_string(keys[k]): toggle(k,e.pressed)
	if e is InputEventMouseButton and e.device!=-1:
		if e.button_index==MOUSE_BUTTON_LEFT: toggle("fire",e.pressed)
		if e.button_index==MOUSE_BUTTON_RIGHT: drag=e.pressed
	if e is InputEventMouseMotion and drag: look+=e.relative
	if e is InputEventJoypadButton:
		var buttons={JOY_BUTTON_A:"jump",JOY_BUTTON_X:"fire",JOY_BUTTON_START:"pause",JOY_BUTTON_LEFT_SHOULDER:"sprint",JOY_BUTTON_Y:"inventory"}
		toggle(buttons.get(e.button_index,""),e.pressed)
	if e is InputEventScreenTouch:
		touch=true
		if e.pressed:
			var job="look"
			for k in (["fire","jump","sprint","pause","inventory","switch_weapon"] if combat_mode else ["fire","jump","sprint","pause","inventory"]):
				if e.position.distance_to(action_at(k))<radius()*1.3: job=k
			if job=="look" and ((e.position.x<size.x*.5)!=config.left) and not fingers.values().has("move"):
				job="move"
				origin=e.position
			fingers[e.index]=job
			toggle(job,true)
		else:
			var job=fingers.get(e.index,"")
			fingers.erase(e.index)
			if job=="move": joy=Vector2.ZERO
			if not fingers.values().has(job): toggle(job,false)
		queue_redraw()
	if e is InputEventScreenDrag:
		match fingers.get(e.index):
			"move": joy=((e.position-origin)/(radius()*1.55)).limit_length()
			"look": look+=e.relative
		queue_redraw()

func reset():
	fingers.clear()
	held.clear()
	joy=Vector2.ZERO
	look=Vector2.ZERO
	drag=false
	queue_redraw()

func axis() -> Vector2:
	var v=Vector2(int(held.get("right",false))-int(held.get("left",false)),int(held.get("back",false))-int(held.get("forward",false)))
	v+=joy
	if config.get("tilt",false) and absf(v.x)<.01 and Input.get_accelerometer().length()>1:
		var angle=Input.get_accelerometer().x/9.81-config.get("tilt_zero",0)
		if absf(angle)>config.get("tilt_dead",.1): v.x=clampf(angle*config.get("tilt_gain",2),-1,1)
	if Input.get_connected_joypads().size():
		var pad=Input.get_connected_joypads()[0]
		v+=Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
		var stick=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
		if stick.length()>config.deadzone: look+=stick*8
	return v.limit_length() if v.length()>config.deadzone else Vector2.ZERO

func _draw():
	if not touch or config.is_empty(): return
	var pad=origin if fingers.values().has("move") else Vector2(.84 if config.left else .16,.74)*size
	var r=radius()
	var ink=Color(1,1,1,config.opacity)
	draw_circle(pad,r*1.7,Color(0,0,0,.25))
	draw_circle(pad+joy*r*1.55,r*.72,ink)
	var labels={"fire":"Pulso","jump":"Saltar","sprint":"Correr","pause":"II","inventory":"Bolsa"}
	if combat_mode:
		labels.inventory="Recarga"
		labels.switch_weapon="Arma"
	for k in labels:
		var p=action_at(k)
		draw_circle(p,r,Color(.05,.13,.17,config.opacity))
		draw_arc(p,r,0,TAU,48,ink,2,true)
		draw_string(ThemeDB.fallback_font,p+Vector2(-r,5),labels[k],HORIZONTAL_ALIGNMENT_CENTER,2*r,int(r*.43),ink)
