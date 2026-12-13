extends SceneTree
# Original vector poses for the keeper of the citadel. Rasterized once at build time.
func _init():
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="256">'
	for i in 4:
		var lift=[4,-6,8,27][i]
		svg+='<g transform="translate(%d %d)" stroke="#201733" stroke-width="6" stroke-linejoin="round">'%[256*i,lift]
		for side in [0,1]:
			svg+='<g transform="translate(%d 0) scale(%d 1)">'%[256*side,1-2*side]
			svg+='<path fill="#523b82" d="M122 90 Q53 18 12 55 Q40 69 8 163 Q34 136 56 192 Q68 164 110 189Z"/>'
			svg+='<path fill="#ffaa59" d="M100 72 Q44 70 56 13 Q68 42 113 39Z"/>'
			svg+='<path fill="#a077ce" d="M104 170 Q39 184 65 221 L113 220Z"/></g>'
		svg+='<path fill="#8561ba" d="M48 115 Q56 42 128 44 Q201 42 208 112 L219 168 Q200 216 128 210 Q48 213 37 169Z"/>'
		svg+='<path fill="#38274e" d="M60 103 Q88 87 128 109 Q168 87 196 103 L187 147 Q126 191 69 147Z"/>'
		svg+='<path fill="#ffbb54" d="M88 66 L79 26 L111 42 L128 10 L147 42 L180 26 L168 66Z"/>'
		svg+='<path stroke="none" fill="#fff2bb" d="M78 108 L115 124 Q76 158 78 108 M178 108 L141 124 Q180 158 178 108"/>'
		svg+='<path fill="#321a38" d="M93 163 Q128 175 163 163 Q128 %d 93 163Z"/>'%[201,213,240,188][i]
		svg+='<path fill="white" stroke-width="2" d="M98 164 L111 166 L108 179Z M158 164 L145 166 L148 179Z"/>'
		svg+='<path fill="#fc7351" d="M128 54 L139 70 L128 85 L117 70Z"/></g>'
	svg+='<g transform="translate(0 256)"></g></svg>'
	var image=Image.new()
	if image.load_svg_from_string(svg)!=OK or image.save_png("res://assets/guardian.png")!=OK: quit(1)
	else: quit()
