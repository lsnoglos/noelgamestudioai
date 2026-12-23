extends SceneTree
const M=preload("res://runtime/model.gd")
const Game=preload("res://runtime/leon.gd")
const Kit=preload("res://runtime/arsenal.gd")
class CampaignBuilder extends "res://exporters/build.gd":
	func stage(d,folder,target,package="org.noel.ceniza",version="1.0"):
		if not super.stage(d,folder,target,package,version): return false
		for file in ["leon.gd","leon_city.gd","arsenal.gd"]:
			if not copy("res://runtime/"+file,"runtime/"+file): return false
		return write("runtime/main.gd","extends Node\nfunc _ready():\n\tadd_child(preload('res://runtime/leon.gd').new())\n")
func _init(): run.call_deferred()
func run():
	var args=OS.get_cmdline_user_args()
	var d=M.create("LeonCeniza")
	d.graphics.fps=30
	for k in ["barbarian","rogue_hooded"]:
		var o=M.instance(k,d.assets[k],0,0)
		if k=="rogue_hooded": M.set_role(o,"enemigo")
		d.levels[0].objects.append(o)
	var b=CampaignBuilder.new()
	if args.size():
		var out=args[0]
		if not b.build(d,"","Android",out,"org.noel.ceniza","0.1"):
			printerr(b.log)
			quit(1)
			return
		quit(0 if DirAccess.copy_absolute(b.result,out.path_join("LeonCeniza.apk"))==OK else 1)
		return
	assert(b.stage(d,"","Linux"),b.error)
	print("STAGED ",b.work)
	var recipes=[]
	for i in Kit.NAMES.size():
		var r=Kit.recipe(i)
		assert(preload("res://editor/model_geometry.gd").valid(r))
		var prompt="Genera con Blender "+r.label
		assert(preload("res://editor/model_studio.gd").matches_request(Kit.exact(prompt),prompt))
		recipes.append(r)
	assert(Kit.search("tanquetas zombies").size()>=2)
	if OS.get_environment("NOEL_RECIPES")!="": FileAccess.open(OS.get_environment("NOEL_RECIPES"),FileAccess.WRITE).store_string(JSON.stringify(recipes))
	var g=Game.new()
	g.save_path="user://test-ceniza-"+str(Time.get_ticks_usec())+".cfg"
	root.add_child(g)
	await process_frame
	g.advance(Vector2.ZERO)
	assert(g.phase=="intro")
	g.timer=4
	g._process(.01)
	assert(g.phase=="brief")
	g.advance(Vector2.ZERO)
	g.hero=Vector2(0,42)
	g.tick(.01)
	assert(g.armed)
	for j in 3:
		g.hero=g.flat(g.foes[0].n)+Vector2(0,2)
		g.yaw=0
		for k in 3:
			g.cooldown=0
			g.fire()
		g.combat(.45)
	assert(g.killed==3)
	g.tick(.01)
	assert(g.phase=="end")
	for i in range(1,7):
		g.timer=4
		g._process(.01)
		assert(g.stage==i and g.phase=="brief")
		g.advance(Vector2.ZERO)
		if i==1:
			g.held=g.foes[0]
			g.combo="ABCD"
			for key in "ABCD": g.struggle(key)
			assert(g.held==null)
			g.damage(999)
			assert(g.phase=="dead")
			g.advance(Vector2.ZERO)
			g.advance(Vector2.ZERO)
		while g.route.size():
			g.hero=g.target()
			g.tick(.01)
		if i==5:
			for f in g.foes: f.life=0; f.burn=.001
			g.tick(.02)
			assert(g.charge>0)
			g.charge=.001
			g.tick(.02)
			assert(g.foes.size()==4)
			for f in g.foes: f.life=0; f.burn=.001
		g.hero=g.target()
		g.tick(.02)
		assert(g.phase=="end",str(i))
		await process_frame
	g.timer=10
	g._process(.01)
	assert(g.phase=="credits")
	# Fixed-step navigation exercises collision, regular firing and ammunition.
	seed(47)
	g.set_process(false)
	for i in 7:
		g.begin(i)
		g.advance(Vector2.ZERO)
		for tick in 2700:
			var dist=26.0
			var enemy=null
			for f in g.foes:
				var q=g.flat(f.n)
				if g.armed and g.hero.distance_to(q)<dist and g.clear_line(g.hero,q) and f.life>0:
					enemy=q
					dist=g.hero.distance_to(q)
			if g.held!=null and tick%4==0: g.struggle(g.combo.left(1))
			g.trigger=enemy!=null and g.ammo>0
			g.stick=Vector2.ZERO if g.trigger else Vector2.UP
			var dir=(enemy if g.trigger else g.target())-g.hero
			g.yaw=atan2(dir.x,-dir.y)
			g._process(1.0/30)
			if g.phase!="play": break
		assert(g.phase=="end","Ruta bloqueada "+str(i))
		await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("PASS Leon 7 missions, grip, waves and 18 recipes")
	quit()
