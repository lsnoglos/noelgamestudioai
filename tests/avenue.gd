extends SceneTree
const F=preload("res://editor/racing.gd")
const C=preload("res://runtime/capsules.gd")
var failures=0
func _init(): run.call_deferred()
func verify(ok,label):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func run():
	var d=F.create()
	var a=d.levels[1]
	var previous=a.objects.duplicate(true)
	C.install(d,a,"city",5)
	verify(a.objects.size()==previous.size()+20 and not F.M.check(d,true),"Generación urbana")
	C.change(d,a,"configure","city",3)
	verify(a.objects.size()==previous.size()+12,"Regeneración acotada")
	C.change(d,a,"remove","city")
	verify(a.objects==previous,"Conservar edición anterior")
	C.install(d,a,"forest",12)
	verify(a.objects.size()==previous.size()+12,"Arboleda")
	var r=preload("res://runtime/race.gd").new()
	root.add_child(r)
	r.setup(d,"")
	r.drive.path=""
	r.command("garage")
	r.road.frame(0,r.mode)
	verify(r.road.showroom and r.road.showroom.visible and not r.road.road.visible,"Exposición en taller")
	r.command("track/0")
	r.road.frame(0,"play")
	verify(r.road.batches.size()>=4 and r.road.road.visible and r.road.rig.rain,"Instancias y lluvia")
	r.queue_free()
	for i in 12:
		OS.delay_msec(16)
		await process_frame
	quit(1 if failures else 0)
