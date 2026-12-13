extends SceneTree
# Three scrolling planes. Outer contours join at the tile boundary.
func _init():
	var svg='<svg width="1536" height="1536" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#50b8ee"/><stop offset=".55" stop-color="#b1eced"/><stop offset="1" stop-color="#ffe8aa"/></linearGradient></defs>'
	svg+='<path fill="url(#sky)" d="M0 0H720V720H0Z"/><circle fill="#fff9cf" cx="540" cy="164" r="64"/><circle fill="#fff6bc" opacity=".23" cx="540" cy="164" r="85"/>'
	svg+='<g transform="translate(730 0)"><path fill="#78bad1" d="M0 377 Q80 353 144 192 Q156 160 173 189 L242 271 L347 124 Q366 98 392 133 L565 314 L608 272 L660 377 V660 H0Z"/>'
	svg+='<path fill="#ceeced" d="M98 286 L144 192 Q156 160 173 189 L230 260 L190 240 L177 269 L146 242Z M278 220 L347 124 Q366 98 392 133 L478 224 L408 201 L381 225 L352 182 L321 216Z"/>'
	svg+='<path fill="#65a7bd" d="M0 374 Q137 216 284 354 Q390 385 436 302 Q542 187 660 374 V660H0Z"/>'
	svg+='<path fill="#509baa" d="M0 392 Q70 360 210 399 T490 372 Q570 334 660 392 V660H0Z"/></g>'
	svg+='<g transform="translate(0 726)">'
	for i in 12:
		var x=23+42*i
		var y=[186,226,159,240,200,258,191,217,159,243,221,178][i]
		svg+='<g transform="translate(%d %d)"><path fill="#347c79" d="M-6 28 H7 L10 228H-9Z"/>'%[x,y]
		for j in 3:
			var t=[0,-37,-73][j]
			var scale=[1,.82,.6][j]
			svg+='<path transform="translate(0 %d) scale(%s)" fill="%s" d="M-38 63 Q-62 66 -42 31 L-15 -22 Q-3 -51 13 -25 L46 35 Q60 65 35 63Z"/>'%[t,scale,["#267f71","#329975","#52b879"][j]]
		svg+='</g>'
	svg+='<path fill="#54b970" d="M0 318 Q132 219 270 313 Q389 361 504 318 V504H0Z"/><path fill="#71d37c" d="M0 355 Q168 390 302 332 Q421 310 504 355 V504H0Z"/></g>'
	svg+='<path transform="translate(530 730)" fill="#fff" opacity=".87" d="M23 77 C-8 77 -5 42 21 42 Q29 20 48 30 C63 -2 105 2 106 37 Q137 29 132 55 Q152 74 118 77Z"/>'
	for i in 2:
		svg+='<g transform="translate(%d 840)" fill="#233955">'%[530+90*i]
		svg+='<path d="M7 31 L22 33 Q43 31 52 23 L66 29 L53 32 Q45 51 27 42 L10 47 L19 39Z M29 35 Q6 %d 40 %d L44 37Z"/><circle fill="#fff" cx="53" cy="27" r="2"/></g>'%([4,4] if i==0 else [63,58])
	svg+='</svg>'
	var img=Image.new()
	if img.load_svg_from_string(svg)!=OK or img.save_png("res://assets/horizon.png")!=OK: quit(1)
	else: quit()
