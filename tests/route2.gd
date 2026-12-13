extends SceneTree
var g
func _init(): run.call_deferred()
func run():
	g=preload("res://runtime/game2.gd").new()
	root.add_child(g)
	var d=preload("res://runtime/model.gd").read("res://examples/NoelAdventure.noel")
	g.setup(d,"")
	await physics_frame
	g.command("start")
	var pad=g.hud.pad
	pad.toggle("right",true)
	pad.toggle("fire",true)
	var jump_ticks=0
	var previous=-1
	var still=0
	var phases={}
	for tick in 3600:
		await physics_frame
		var x=int(g.hero.position.x)
		var jump=[640,1030,1650,2120,2640,3020,3380,3670] if g.idx==0 else [590,875,1650,1900,3100]
		if g.boss and g.boss.active:
			phases[g.boss.phase]=true
			pad.toggle("right",g.boss.p.x-x>440)
		if jump_ticks>0: jump_ticks-=1
		elif g.hero.is_on_floor() and (jump.any(func(k):return abs(k-x)<5) or still>15):
			pad.toggle("jump",true)
			jump_ticks=23
		else: pad.toggle("jump",false)
		still=still+1 if previous==x else 0
		previous=x
		if tick%120==0: print(tick," · ",g.idx," ",g.hero.position," ♥",g.health," ×",g.lives," score=",g.state.score," ",g.state.powers.keys())
		if g.mode!="play" or still>600: break
	print(g.mode," · fases ",phases," · ",g.state.score," puntos")
	var ok=g.mode=="win" and g.idx==1 and phases.size()==2
	if ok:
		g.command("again")
		ok=g.idx==0 and g.state.round_no==2 and g.state.multiplier>1
	g.queue_free()
	for i in 10:
		OS.delay_msec(15)
		await physics_frame
	quit(0 if ok else 1)
