extends Control
var studio
var bounds=Rect2()
var painting=false
var last=Vector2i(-1,-1)
var image:Image
var texture

func redraw():
	image=studio.composite()
	texture=ImageTexture.create_from_image(image)
	queue_redraw()

func _draw():
	if not image: return
	var dim=Vector2(image.get_size())
	var ratio=minf(size.x/dim.x,size.y/dim.y)
	bounds=Rect2((size-dim*ratio)/2,dim*ratio)
	draw_rect(Rect2(Vector2.ZERO,size),Color("101926"))
	for y in ceili(bounds.size.y/16):
		for x in ceili(bounds.size.x/16):
			draw_rect(Rect2(bounds.position+Vector2(x,y)*16,Vector2.ONE*16).intersection(bounds),Color("47516a" if (x+y)%2 else "333d54"))
	draw_texture_rect(texture,bounds,false)
	if ratio>11:
		for x in int(dim.x):
			var p=bounds.position+Vector2(x*ratio,0)
			draw_line(p,p+Vector2(0,bounds.size.y),Color(1,1,1,.1))
		for y in int(dim.y):
			var p=bounds.position+Vector2(0,y*ratio)
			draw_line(p,p+Vector2(bounds.size.x,0),Color(1,1,1,.1))

func flood(src,pt,color):
	var prev=src.get_pixelv(pt)
	var q=[pt]
	var rect=Rect2i(Vector2i.ZERO,src.get_size())
	var first=true
	while q:
		var cur=q.pop_back()
		if not rect.has_point(cur) or src.get_pixelv(cur)!=prev: continue
		src.set_pixelv(cur,color)
		if first and src.get_pixelv(cur)==prev: return
		first=false
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: q.append(cur+offset)

func _gui_input(e):
	if not image: return
	if e is InputEventMouseButton:
		painting=e.pressed and e.button_index in [1,2]
		last=Vector2i(-1,-1)
	if not painting or not bounds.has_point(e.position): return
	var pt=Vector2i((e.position-bounds.position)/bounds.size*Vector2(image.get_size()))
	var src=studio.image()
	var color=Color.TRANSPARENT if studio.tool=="Borrar" or e.button_mask&MOUSE_BUTTON_MASK_RIGHT else studio.ink.color
	if studio.tool=="Rellenar":
		flood(src,pt,color)
		painting=false
	elif studio.tool=="Muestra":
		studio.ink.color=image.get_pixelv(pt)
		painting=false
	else:
		var count=1 if last.x<0 else maxi(absi(last.x-pt.x),absi(last.y-pt.y))
		var brush=Vector2i.ONE*int(studio.brush.value)
		for i in count:
			var p=pt if last.x<0 else Vector2i(Vector2(last).lerp(pt,float(i+1)/count))
			src.fill_rect(Rect2i(p-brush/2,brush),color)
		last=pt
	redraw()
