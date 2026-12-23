extends SceneTree
const Bank=preload("res://editor/asset_bank.gd")
const Plan=Bank.Plan
var checks=0
func _init(): run.call_deferred()
func verify(ok,what):
	if not ok:
		printerr("FAIL ",what)
		quit(1)
		return false
	print("PASS ",what)
	checks+=1
	return true

func run():
	var part={"shape":"torno","center":[0,0,0],"size":[1,1,1],"name":"Cuenco","finish":"paint","joint":"fijo","path":[[.27,0,0],[.24,.1,0],[.49,.37,0],[.45,.4,0]]}
	var pipe={"shape":"tubo","center":[0,0,.15],"size":[.055,.1,.1],"name":"Asa","finish":"brass","joint":"bisagra","path":[[.32,0,.02],[.62,0,.11],[.45,0,.22]]}
	var plan={"label":"Copa orbital","parts":[part,pipe]}
	if not verify(Plan.valid(plan),"Perfil y curva libres"): return
	var bad=plan.duplicate(true)
	bad.parts[0].path[1][1]=-1
	if not verify(not Plan.valid(bad),"Perfil no monótono rechazado"): return
	bad.parts[0]=part.duplicate(true)
	bad.parts[0].code="print(1)"
	if not verify(not Plan.valid(bad),"No se acepta código"): return
	if not verify(Plan.identify("Quiero un vehículo abandonado")=="wreck" and Plan.score("vehículo abandonado","automóvil carbonizado")==2,"Sinónimos locales"): return
	var home=load("res://editor/home.tscn").instantiate()
	root.add_child(home)
	home.start(preload("res://editor/combat_arena.gd").create(),"Modelos 3D")
	var app=home.current
	var s=app.services
	var bank=s.foundry
	bank.root=ProjectSettings.globalize_path("user://test_assets/"+Bank.Model.uid())
	if not verify(bank.enqueue("Prueba","custom","natural",0,[],{"plan":plan}),"Cola"): return
	bank.enqueue("Prueba","custom","natural",0,[],{"plan":plan})
	if not verify(bank.queue.size()==1,"Deduplicación"): return
	if "--generate" in OS.get_cmdline_user_args():
		bank.enqueue("Tanqueta","auto","natural",0)
		var until=Time.get_ticks_msec()+200000
		while bank.queue or bank.active:
			await process_frame
			if bank.failure or Time.get_ticks_msec()>until:
				verify(false,bank.notice)
				return
		print("STORE ",bank.root)
		var list=Bank.folder_entries(bank.root)
		if not verify(list.size()==2,"Dos trabajos secuenciales"): return
		var rec=Bank.folder_entries(bank.root,"Copa")[0]
		if not verify(rec.record.meters[0]>1.08 and rec.record.meters[1]<.45,"Radio y altura del torno"): return
		var panel=preload("res://editor/asset_studio.gd").new()
		panel.open(app)
		await process_frame
		panel.inspect(rec.dir)
		if not verify(panel.viewer.metadata.faces==rec.record.versions.android.faces,"Visor versión móvil"): return
		panel.viewer.play(panel.viewer.metadata.animations[0])
		if not verify(panel.viewer.player.is_playing(),"Animación del visor"): return
		panel.queue_free()
		await process_frame
		if not verify(rec.record.versions.pc.godot_clips.size()>0,"Movimiento reimportado"): return
		bank.enqueue("Prueba","custom","natural",0,[],{"plan":plan})
		if not verify(not bank.queue and bank.last==rec.dir,"Caché verificada"): return
		var n=app.db.data.assets.size()
		var meta=rec.record.meta.duplicate(true)
		meta.ambient_clip=rec.record.versions.android.godot_clips[0]
		s.import_glb(rec.dir.path_join("android.glb"),meta)
		if not verify(app.db.data.assets.size()==n+1,"Añadir al proyecto"): return
		var world=preload("res://runtime/world.gd").new()
		root.add_child(world)
		var entry=app.db.data.assets[app.panel.asset_key]
		var obj=Bank.Model.instance(app.panel.asset_key,entry,3,3)
		world.spawn(app.db.data,obj,app.db.root,true)
		if not verify(Bank.Lib.animator(world.nodes[obj.id]).is_playing(),"Clip en mundo jugable"): return
		world.queue_free()
		var path=bank.root.path_join("test.nls")
		if not verify(app.db.save(path),"Guardar proyecto NLS"): return
		var db=preload("res://editor/storage.gd").new()
		if not verify(db.open(path) and db.data.assets.size()==n+1,"Reabrir NLS"): return
		bank.enqueue("Robot","auto","natural",0)
		await process_frame
	s.cancel()
	if not verify(bank.queue.is_empty() and not bank.active and s.pid<=0,"Cancelar"): return
	quit()
