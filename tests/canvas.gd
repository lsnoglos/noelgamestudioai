extends SceneTree
const F=preload("res://editor/platforms.gd")
var errors=0
func verify(ok,msg):
	print("PASS " if ok else "FAIL ",msg)
	if not ok: errors+=1
func _init(): run.call_deferred()
func run():
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(F.create("Pruebas",12000,880,23),"Propiedades")
	await process_frame
	var app=home.current
	var c=app.stage
	c.fit_all()
	verify(c.screen(Vector2.ZERO).x>=0 and c.screen(Vector2(12000,880)).x<=c.size.x and c.focus==Vector2(6000,440),"Encuadre del escenario completo")
	c.fit=false
	c.zoom=1.7
	c.focus=Vector2(920,380)
	var dst=Vector2(953.25,383.5)
	verify(c._can_drop_data(c.screen(dst),"sky") and app.area().objects.is_empty(),"Vista previa sin mutar")
	c._drop_data(c.screen(dst),"sky")
	var o=app.obj()
	verify(Vector2(o.x,o.y).distance_to(dst)<.01 and c.pick(dst)==o.id,"Posición de edición independiente del parallax")
	c.focus.x+=600
	verify(c.pick(dst)==o.id and not c._can_drop_data(c.screen(Vector2(-1,42)),"sky"),"Paneo y límites")
	c._drop_data(c.screen(Vector2(2,3)),"frog")
	verify(app.obj().x==32 and app.obj().y==32,"El sprite cabe en la esquina")
	c.corner=Vector2.ONE
	c.resize_to(Vector2(125,100),true)
	c.finish_resize()
	verify(app.obj().w==125 and app.obj().h==125,"Redimensionar con proporción")
	c.brush="grass"
	c.tool="Pincel"
	for _pass in 2:
		c.paint_at(Vector2(5,400))
		c.paint_at(Vector2(648,400))
		c.finish_stroke()
	var tiles=app.area().objects.filter(func(t):return t.role=="suelo")
	verify(tiles.size()==11 and tiles[10].x-tiles[0].x==640,"Pincel rápido, sin huecos ni duplicados con guía de 23 px")
	c.paint_at(Vector2(5,340))
	c.finish_stroke()
	verify(app.area().objects[2].asset=="dirt" and app.area().objects.back().asset=="grass","Conexión vertical de terreno sólido")
	c.tool="Rellenar"
	c.brush="stone"
	c.paint_at(Vector2(300,400))
	c.finish_stroke()
	verify(app.area().objects.filter(func(t):return t.asset=="stone").size()==10,"Relleno limitado a vecinos iguales")
	quit(1 if errors else 0)
