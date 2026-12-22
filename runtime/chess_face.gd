extends Control
var mood=""
func _draw():
	var ink=Color("32213a")
	var center=Vector2(22,22)
	draw_circle(center,20,Color("ff8363") if mood=="•︵•" else Color("ffca64"))
	draw_circle(center,19,Color("ffe6a2"),false,1.5,true)
	for side in [-1,1]:
		var eye=center+Vector2(7*side,-3)
		if mood=="－.－":
			draw_line(eye-Vector2(4,0),eye+Vector2(4,0),ink,2,true)
		else:
			draw_circle(eye,5 if mood=="⊙○⊙" else 4,Color.WHITE)
			draw_circle(eye+Vector2(1,-2 if mood=="•.o" else 0),2.6,ink)
		var tilt=4 if mood=="•︵•" else (-3 if mood=="¬‿¬" and side==1 else 0)
		draw_line(eye+Vector2(-4*side,-9+tilt),eye+Vector2(4*side,-9),ink,2,true)
	if mood=="⊙○⊙": draw_circle(center+Vector2(0,8),4,ink)
	elif mood=="•︵•": draw_arc(center+Vector2(0,14),7,PI*1.2,PI*1.8,14,ink,2,true)
	elif mood in ["¬‿¬","•‿•"]: draw_arc(center+Vector2(0,2),9,.35,2.65,14,ink,2,true)
	else: draw_line(center+Vector2(-4,9),center+Vector2(5,9),ink,2,true)
