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
	app.navigate("Capas")
	c.active_layer=0
	var options=app.panel.options2
	options.change("opacity",.23)
	var before=app.db.data.duplicate(true)
	for mode in ["Enfoque","Aislamiento","Normal"]:
		c.mode=mode
		c.queue_redraw()
		await process_frame
	verify(before==app.db.data and app.area().layers[0].opacity==.23,"Modos de capa no destructivos")
	options.change("duplicate",0)
	verify(app.area().layers.size()==14 and c.art.groups[app.area().layers[1].id].size()==1,"Duplicar capa con instancias propias")
	var id=app.area().layers[1].id
	options.change("move",3)
	options.change("group","Paisaje")
	options.change("group_locked",true)
	verify(app.area().layers[4].id==id and not c.writable(4),"Orden y bloqueo de grupo")
	options.change("group_locked",false)
	options.change("remove",0)
	verify(app.area().layers.size()==13 and not c.art.groups.has(id),"Eliminar capa e instancias")
	c.manual_layer=false
	c.brush="night"
	app.apply_background()
	verify(app.area().objects.back().w==12000 and app.area().objects.back().h==880,"Ajustar fondo en área extensa")
	c._drop_data(c.screen(Vector2(400,300)),"frog")
	var roster=preload("res://editor/roster.gd")
	roster.edit(app,"Jefe",false)
	verify(app.obj().role=="jefe" and app.obj().components.hp==260,"Rol de jefe individual")
	roster.edit(app,"Animal",true)
	verify(app.area().objects.filter(func(it):return it.get("kind")=="Animal").size()==2,"Aplicar plantilla a todos")
	verify("0 jugadores" in F.M.check(app.db.data,true),"Diagnóstico de jugadores")
	quit(1 if errors else 0)
