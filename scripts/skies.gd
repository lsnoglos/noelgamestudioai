extends SceneTree
## Original, reproducible pixel atlas with exact sprite cells.
func _init():
	var img=Image.create(512,352,false,Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	var index={}
	var rng=RandomNumberGenerator.new()
	rng.seed=357
	var times=[["day","Día","2284dd","bff5fc"],["dawn","Amanecer","6751a9","ffcc93"],["sunset","Atardecer","293076","ff7841"],["night","Noche","080e33","4758ab"]]
	for i in 4:
		var t=times[i]
		var origin=Vector2i(i%2*256,int(i/2)*144)
		for y in 144:
			img.fill_rect(Rect2i(origin+Vector2i(0,y),Vector2i(256,1)),Color(t[2]).lerp(Color(t[3]),y/143.0))
		if i==3:
			for star in 116: img.set_pixelv(origin+Vector2i(rng.randi_range(0,255),rng.randi_range(0,104)),Color("cbebff"))
		var sun=origin+Vector2i(181,[43,114,97,32][i])
		for x in range(-20,21):
			for y in range(-20,21):
				if x*x+y*y<274 and (i!=3 or Vector2(x-7,y+4).length()>15):
					img.set_pixelv(sun+Vector2i(x,y),Color(["fff9bd","fff6bb","ffdc89","c1ecfc"][i]))
		index[t[0]]=entry("Cielo · "+t[1],0,1280,720,[origin.x,origin.y,256,144],"fondo cielo "+t[1])
	for i in 4:
		var org=Vector2i(i*96,288)
		var tone=Color(["218873","546b8c","b04437","2573a4"][i])
		for x in 96:
			for y in 64:
				var c=Color.TRANSPARENT
				if i<2:
					if abs(x-48)<6 and y>32: c=Color("694048")
					if (Vector2(x-48,y-26)*Vector2(.78,1)).length()<24 or (i==1 and abs(x-48)<y*.6 and y<52):
						c=tone.lightened(.22 if x+y<65 else 0.0)
				elif y>13+abs(x-49)*.92:
					c=tone.darkened(.2 if x<48 else 0.0)
					if y<23+abs(x-49)*.55: c=Color("ffbd65" if i==2 else "fff7ee")
				img.set_pixelv(org+Vector2i(x,y),c)
		index[["tree","pine","volcano","snow"][i]]=entry(["Árbol","Pino","Volcán","Nevado"][i],4 if i<2 else 1,192 if i<2 else 480,128 if i<2 else 320,[org.x,org.y,96,64],"vegetación montaña")
	img.save_png("res://assets/skies.png")
	for e in index.values(): e.sha256=FileAccess.get_sha256("res://assets/skies.png")
	FileAccess.open("res://assets/skies.json",FileAccess.WRITE).store_string(JSON.stringify(index,"  ")+"\n")
	quit()
func entry(title,layer,w,h,frame,tags):
	return {"label":title,"layer":layer,"file":"skies.png","role":"adorno","author":"Noel Game Studio AI","license":"CC0-1.0","tags":tags,"w":w,"h":h,"fps":1,"frames":[frame]}
