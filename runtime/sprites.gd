extends RefCounted
const Library=preload("res://runtime/library.gd")
var textures={}
var entries={}
var groups={}
var layers=[]
var root=""
var error=""

func prepare(d,a,folder):
	entries=d.assets
	root=folder
	groups={}
	layers=a.layers
	error=""
	for l in layers: groups[l.id]=[]
	for o in a.objects:
		groups[o.layer].append(o)
		texture(entries[o.asset])

func texture(e):
	var file=e.file
	if not textures.has(file):
		var img=Image.new()
		var bytes=FileAccess.get_file_as_bytes(Library.resolve(e,root))
		if bytes.size()<24 or bytes.slice(16,20).hex_encode().hex_to_int()>8192 or bytes.slice(20,24).hex_encode().hex_to_int()>8192 or img.load_png_from_buffer(bytes)!=OK:
			error="PNG inválido · "+file
			return null
		textures[file]=ImageTexture.create_from_image(img)
	return textures[file]

static func frame(e,index):
	var b=e.frames[posmod(int(index),e.frames.size())]
	return Rect2(b[0],b[1],b[2],b[3])

func icon(e):
	var src=texture(e)
	if not src: return null
	var part=AtlasTexture.new()
	part.atlas=src
	part.region=frame(e,0)
	return part

static func coord(l,o,scroll,seconds):
	if o.get("backdrop",false): return Vector2(o.x,o.y)
	var pos=Vector2(o.x,o.y)+scroll*(1.0-l.parallax)+Vector2(l.speed*seconds,0)
	if l.repeat>0: pos.x=fposmod(pos.x-scroll.x+o.w,l.repeat)+scroll.x-o.w
	return pos

func paint(canvas,view,seconds,states={},selected=[],offset=Vector2.ZERO,scale=1.0,editing={}):
	for l in layers:
		if not l.visible: continue
		var alpha=l.opacity
		if editing:
			var depth=absi(layers.find(l)-editing.layer)
			if editing.mode=="Aislamiento" and depth: continue
			if editing.mode=="Enfoque": alpha=1.0 if not depth else .5/(1+depth*.55)
		for o in groups[l.id]:
			if o.hidden: continue
			var s=states.get(o.id,{})
			if s.get("gone",false): continue
			var p=s.get("p",Vector2(o.x,o.y) if editing else coord(l,o,view.position,seconds))
			var dim=s.get("dim",Vector2(o.w,o.h))
			if not view.intersects(Rect2(p-dim*.5,dim)): continue
			var e=entries[o.asset]
			if not textures.has(e.file): continue
			var clip=e.get("clips",{}).get(s.get("clip","reposo"),[])
			var count=int(seconds*e.fps)
			if not e.get("loop",true): count=mini(count,(clip.size() if clip else e.frames.size())-1)
			var idx=clip[count%clip.size()] if clip else count
			if s.get("dead",false): idx=e.frames.size()-1
			var col=Color(o.tint)
			col.a*=alpha*s.get("fade",1.0)
			if s.get("hit",0)>0: col=col.lerp(Color("ff6655"),.72)
			var flip=-1 if s.get("left",false) else 1
			canvas.draw_set_transform(offset+p*scale,deg_to_rad(o.angle),Vector2(flip,1)*scale)
			var box=Rect2(-dim*.5,dim)
			canvas.draw_texture_rect_region(textures[e.file],box,frame(e,idx),col)
			if o.id in selected:
				canvas.draw_rect(box,Color("153048"),false,5/scale)
				canvas.draw_rect(box,Color("ffdf65"),false,2/scale)
	canvas.draw_set_transform(Vector2.ZERO)
