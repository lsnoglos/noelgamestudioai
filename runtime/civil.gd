extends Node3D
## Local, articulated cycle. The session clock controls the clip, including pauses.
const Library=preload("res://runtime/library.gd")
var player=AnimationPlayer.new()
var clip=Animation.new()
var body
var palette={}

func limb(parent,at,size,tint):
	var obj=MeshInstance3D.new()
	var mesh=CapsuleMesh.new()
	mesh.radial_segments=8
	mesh.rings=3
	mesh.radius=.5
	mesh.height=2
	obj.mesh=mesh
	obj.scale=Vector3(size.x,size.y*.5,size.z)
	obj.position=at
	if not tint in palette:
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(tint)
		mat.roughness=.77
		palette[tint]=mat
	obj.material_override=palette[tint]
	parent.add_child(obj)
	return obj

func joint(parent,id,at,side,amount,rest=0.0,flex=false):
	var part=Node3D.new()
	part.name=id+str(side)
	parent.add_child(part)
	part.position=at
	var track=clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(track,get_path_to(part))
	for phase in 9:
		var x=phase*PI*.25
		var angle=amount*(maxf(0,side*sin(x)) if flex else side*cos(x))+rest
		clip.rotation_track_insert_key(track,phase*.125,Quaternion(Vector3.RIGHT,angle))
	return part

func build(id):
	var pants=["27334c","373048","2c475e"][id%3]
	var shirt=["efa93b","dc513e","22c6af","9f80ed","79abe5","f0ece0"][id%6]
	var skin=["ac6c4c","d99e71","81533e","e7b899"][id%4]
	var hair=["352534","58332e","2b2220","965a3a"][id%4]
	body=Node3D.new()
	body.name="Torso"
	add_child(body)
	limb(body,Vector3(0,1.18,0),Vector3(.46,.68,.285),shirt)
	limb(body,Vector3(0,.922,0),Vector3(.4,.27,.28),pants)
	limb(body,Vector3(0,1.47,0),Vector3(.14,.21,.16),skin)
	limb(body,Vector3(0,1.631,-.01),Vector3(.235,.313,.25),skin)
	limb(body,Vector3(0,1.732,.012),Vector3(.257,.184,.28),hair)
	limb(body,Vector3(0,1.64,.117),Vector3(.216,.208,.09),hair)
	for side in [-1,1]:
		limb(body,Vector3(side*.048,1.634,-.125),Vector3(.021,.024,.023),hair)
		var arm=joint(body,"Arm",Vector3(.232*side,1.358,0),side,-.43)
		limb(arm,Vector3(0,-.121,0),Vector3(.148,.33,.166),shirt)
		var elbow=joint(arm,"Elbow",Vector3(0,-.276,0),side,-.14,.32)
		limb(elbow,Vector3(0,-.12,0),Vector3(.106,.33,.11),skin)
		limb(elbow,Vector3(0,-.303,0),Vector3(.098,.154,.111),skin)
		var leg=joint(body,"Leg",Vector3(side*.1,.89,0),side,.486,.08)
		limb(leg,Vector3(0,-.2,0),Vector3(.191,.522,.205),pants)
		var knee=joint(leg,"Knee",Vector3(0,-.407,0),side,-.86,-.10,true)
		limb(knee,Vector3(0,-.18,0),Vector3(.137,.438,.162),pants)
		limb(knee,Vector3(0,-.389,-.051),Vector3(.16,.129,.285),"201f29")
	clip.length=1.0
	var animations=AnimationLibrary.new()
	animations.add_animation("walk",clip)
	add_child(player)
	player.add_animation_library("",animations)
	player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	Library.animate(self,{"animations":{"caminar":"walk"}},"caminar")

func step(phase):
	player.seek(fposmod(phase/TAU,1),true)
	body.position.y=.034*absf(cos(phase))
	body.rotation.y=sin(phase)*.095
