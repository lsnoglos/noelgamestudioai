extends SceneTree
const M=preload("res://runtime/model.gd")
const C=preload("res://runtime/capsules.gd")
const State=preload("res://runtime/combat_state.gd")
const Sound=preload("res://runtime/audio.gd")
const Tools=preload("res://ai/tools.gd")
var errors=0

func check(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: errors+=1

func _init(): run.call_deferred()

func run():
	var d=M.create("Laboratorio de combate")
	var a=d.levels[0]
	a.width=40
	a.depth=40
	a.objects.append(M.instance("knight",d.assets.knight,0,0))
	var enemy=M.instance("skeleton_warrior",d.assets.skeleton_warrior,0,-8)
	enemy.components.speed=0
	enemy.components.range=0
	a.objects.append(enemy)
	var tools=Tools.new()
	var proposal={"ops":[{"tool":"capsule.set","key":"fps","value":85},{"tool":"capsule.set","key":"arsenal","value":24},{"tool":"capsule.set","key":"shield","value":100},{"tool":"capsule.set","key":"pulse_fx","value":1.0}]}
	var next=tools.plan_area(d,0,proposal)
	check(next and not a.has("capsules") and M.check(next,true)=="","Instalación transaccional de cuatro capacidades")
	if not next: quit(1); return
	var area=next.levels[0]
	check(C.find(area,"motion")>=0 and C.find(area,"fps")>=0 and C.find(area,"arsenal")>=0,"Dependencias de las cápsulas")
	var grammar=tools.compact(d,0,"Primera persona, armas, escudo y efectos de disparo")
	check(grammar.get("schema",{}).get("properties",{}).has_all(["fps","arsenal","shield","pulse_fx"]),"Catálogo compacto de combate para Qwen")
	var state=State.new()
	state.bind(area)
	check(state.shoot()==24 and state.mags[0]==23 and state.shoot()==0,"Cadencia y munición")
	check(state.select(1) and state.mags[1]==24 and state.select(0),"Cargadores independientes")
	state.tick(1)
	check(state.reload() and state.shoot()==0,"Recarga bloquea disparo")
	state.tick(2)
	check(state.mags[0]==24 and state.reserves[0]==95,"Recarga conserva municiones")
	check(state.absorb(40)==0 and state.shield==60,"Escudo absorbe daño")
	state.tick(3)
	check(state.shield==60,"Espera antes de regeneración")
	state.tick(2)
	check(state.shield==100 and state.absorb(125)==25,"Regeneración y daño residual")
	var legacy=State.new()
	legacy.bind(a)
	check(not legacy.first_person and legacy.absorb(25)==25,"Aventura anterior sin cambios")
	var racing=preload("res://editor/racing.gd").create()
	check(not C.supports(racing,"fps"),"No instalar FPS en controlador Racing")
	var game=preload("res://runtime/game.gd").new()
	root.add_child(game)
	game.setup(next,"",0,true)
	game.command("start")
	for i in 5: await physics_frame
	game.follow()
	check(game.combat.first_person and game.combat_fx.weapon.visible and not game.hero.get_node("Art").visible,"Cámara FPS y arma 3D")
	var foe=game.enemies[0]
	var hp=foe.hp
	game.fire()
	check(game.combat.mags[0]==23 and foe.hp<hp,"Disparo real con raycast y daño")
	game.immune=0
	var health=game.health
	game.damage(30)
	check(game.combat.shield==70 and game.health==health,"Escudo integrado con salud del jugador")
	game.command("switch_weapon")
	check(game.combat.slot==1,"Cambio de arma desde control táctil")
	game.command("pause")
	check(not game.combat_fx.weapon.visible and not game.combat_hud.visible,"Pausa oculta presentación de combate")
	for key in Sound.ENERGY_SOUNDS:
		var wav=Sound.synth(key,90)
		check(wav and wav.get_length()>.1,"Sonido original "+key)
	game.queue_free()
	for i in 15: await process_frame
	var store=preload("res://editor/storage.gd").new()
	store.adopt(next)
	var path=ProjectSettings.globalize_path("user://qa/combat-"+M.uid()+".nls")
	check(store.save(path) and store.open(path) and C.read(store.data.levels[0],"shield",0)==100,"Guardar y reabrir cápsulas en NLS")
	var build=preload("res://exporters/build.gd").new()
	var ok=build.stage(store.data,store.root,"Windows")
	check(ok and FileAccess.file_exists(build.work.path_join("runtime/combat_fx.gd")),"Preparar runtime completo para exportación")
	quit(1 if errors else 0)
