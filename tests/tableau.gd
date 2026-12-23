extends SceneTree
const F=preload("res://editor/tableau_factory.gd")
const M=preload("res://runtime/model.gd")
const S=preload("res://runtime/lantern_session.gd")
var failed=false
func _init(): run.call_deferred()
func check(value,title):
	if not value: failed=true
	print("PASS " if value else "FAIL ",title)
	return value
func run():
	var d=F.create()
	check(not M.check(d,true),"Validación "+M.check(d,true))
	var bad=d.duplicate(true)
	bad.levels[0].set.cast[0].parts[2]=9
	check(M.check(bad,true)!="","Bloqueo de atlas inválido")
	var s=S.new()
	s.begin(d,0)
	for chapter in d.levels.size():
		if s.mode=="won": s.press(KEY_ENTER)
		s.press(KEY_ENTER)
		for frame in 4200:
			if s.mode!="fight": break
			if s.grab>0: s.press(s.combo[s.index])
			var dir=1
			for o in s.scene.cast:
				if o.type in [1,2,3,4] and absf(o.x-s.hero.x)<300: dir=0
			if s.ammo>=6 and frame%66==0: s.press(KEY_K)
			s.tick(1.0/60,dir,true)
		if not check(s.mode==("end" if chapter==6 else "won"),"Área %d  %s  vida=%d enemigos=%d x=%d"%[chapter,s.mode,s.hero.life,s.count,s.hero.x]): break
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.open_tableau()
	var app=home.current
	var edit=app.tableau
	await process_frame
	edit.insert(6)
	edit.change(1,edit.view.selected,"modules")
	edit.move(edit.view.selected,1580,492)
	check(app.area().set.cast.back().x==1580,"Editar iglesia")
	edit.travel(true)
	check(app.area().set.cast.back().x!=1580,"Deshacer")
	edit.travel(false)
	edit.insert(5)
	edit.change(4,edit.view.selected,"modules")
	edit.find_type(0)
	edit.change([0,0,0,3],edit.view.selected,"parts")
	check(app.area().set.cast[0].parts[3]==3,"Montar personaje")
	edit.prompt.text="3 zombis rápidos y 1 casa"
	edit.from_text()
	check(app.area().set.cast[-2].speed==175 and app.area().set.cast[-1].type==5,"Construir desde texto")
	edit.add_level(true)
	check(app.db.data.levels.size()==8,"Duplicar área")
	edit.remove_area()
	var pad=edit.draw_part(0,0)
	pad.source.fill_rect(Rect2i(12,12,27,33),Color.TOMATO)
	pad.confirmed.emit()
	pad.hide()
	await process_frame
	var part=app.area().set.cast[0].parts[0]
	if not check(part is String and app.db.data.assets.has(part),"Adjuntar dibujo"):
		quit(1)
		return
	edit.play()
	await process_frame
	var game=edit.preview
	var tap=InputEventScreenTouch.new()
	tap.index=0
	tap.position=game.size*.5
	tap.pressed=true
	game._gui_input(tap)
	check(game.session.mode=="fight","Continuar con toque")
	tap.position=game.offset()+Vector2(176,563)*game.mag
	game._gui_input(tap)
	check(game.held.get(0)==KEY_D,"Botón táctil de avance")
	tap.pressed=false
	game._gui_input(tap)
	check(not game.held,"Soltar botón")
	game.session.tick(.04,1,true)
	check(game.session.hero.x!=app.area().set.cast[0].x,"Simulación aislada")
	edit.stop()
	var path="user://test_tableau.nls"
	check(app.db.save(path) and app.db.open(path) and app.db.data.levels.size()==7 and app.area().set.cast[0].parts[3]==3,"NLS "+app.db.error)
	var build=preload("res://exporters/build.gd").new()
	check(build.stage(app.db.data,app.db.root,"Android") and FileAccess.file_exists(build.work+"/assets/retablo00.webp.bytes"),"Juego autónomo "+build.error)
	check(FileAccess.file_exists(build.work+"/resources/"+part+".png.bytes"),"Dibujo incluido en el juego")
	print("GAME_DIR=",build.work)
	await process_frame
	quit(int(failed))
