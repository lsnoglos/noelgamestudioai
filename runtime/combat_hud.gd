extends Control
const State=preload("res://runtime/combat_state.gd")
var state
var health=100.0
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _draw():
	if not state or not state.first_person: return
	var ink=Color("e4faff")
	var mid=size*.5
	var gap=5+state.recoil*8
	for axis in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		draw_line(mid+axis*gap,mid+axis*(gap+8),ink,2,true)
	draw_circle(mid,1.5,ink)
	var font=ThemeDB.fallback_font
	var width=clampf(size.x*.27,100,280)
	var box=Rect2((size.x-width)*.5,16,width,12)
	if state.shield_max>0:
		draw_rect(box,Color("132a40"))
		draw_rect(Rect2(box.position,Vector2(width*state.shield/state.shield_max,12)),Color("51dafa"))
		draw_rect(box,ink,false,1)
		draw_string(font,box.position+Vector2(0,30),"ESCUDO %d / %d"%[roundi(state.shield),roundi(state.shield_max)],0,-1,14,ink)
	if state.armed:
		var pos=Vector2(size.x-190,size.y*.35)
		draw_rect(Rect2(pos-Vector2(8,28),Vector2(180,74)),Color("081321d9"))
		draw_string(font,pos,State.NAMES[state.slot].to_upper(),0,-1,17,state.color())
		var ammo="RECARGANDO" if state.reload_left>0 else "%d / %d"%[state.mags[state.slot],state.reserves[state.slot]]
		draw_string(font,pos+Vector2(0,28),ammo,0,-1,23,ink)
	if state.shield_flash>0:
		draw_rect(Rect2(Vector2.ZERO,size).grow(-3),Color(.2,.8,1,state.shield_flash*.85),false,6)
