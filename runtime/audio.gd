extends Node
const Library=preload("res://runtime/library.gd")
const MUSIC=["ruta","motor","ambiente","fortaleza","jefe"]
const THEMES={"turbo":[39,46,54,63,70,78],"motor":[32,32],"ruta":[40,47,52,55,59,64,59,55,38,45,50,54,57,62,57,54],"freno":[89,84,77],"perro":[55,41,55,39],"acelerar":[34,38,42,45],"fortaleza":[45,52,60,57,48,55,57,60,41,48,56,60,44,51,56,63],"jefe":[38,50,38,57,41,53,41,60,39,51,39,58,37,49,37,56],"cura":[67,71,74,79],"ambiente":[50,57,62,65,64,57,53,60,48,55,60,64,62,55,52,57],"salto":[62,69],"paso":[33],"pulso":[79,71,64],"impacto":[46,32],"premio":[76,83,88],"daño":[41,34],"victoria":[62,66,69,74,81],"derrota":[57,53,50,38]}
const ENERGY_SOUNDS=["energy_pulse","energy_plasma","energy_nova","shield_hit","energy_reload"]
static var samples={}
var project={}
var folder=""
var bg:AudioStreamPlayer

static func synth(key:String,tempo:int) -> AudioStreamWAV:
	var id=key+str(tempo)
	if samples.has(id): return samples[id]
	if key in ENERGY_SOUNDS:
		samples[id]=energy_sound(key)
		return samples[id]
	var track=key in MUSIC
	var rate=16000
	var count=int(rate*(60.0/maxi(30,tempo) if track else (.06 if key in ["paso","pulso"] else .13)))
	var pcm=PackedByteArray()
	var notes=THEMES[key]
	pcm.resize(count*notes.size()*2)
	for j in notes.size():
		var hz=440.0*pow(2.0,(notes[j]-69)/12.0)
		for i in count:
			var t=float(i)/rate
			var phase=t*TAU*hz
			var q=float(i)/count
			var sample=(sin(phase)+.26*sin(2*phase)+.15*sin(3.01*phase))*minf(q*24,1)*pow(1-q,2)
			if key=="motor": sample=(.55*sin(phase)+.31*sin(phase*3)+.12*sin(phase*7))*minf(1,q*90)*minf(1,(1-q)*90)
			elif key=="turbo":
				var u=float(j+q)/notes.size()
				sample=(sin(phase*(1+q*.17))*.45+sin(phase*7.1)*.12+sin(phase*phase)*.32)*sin(PI*minf(1,u+.18))*minf(1,32*q)
			elif track: sample+=.52*sin(phase*.5)*sin(PI*q)+.16*sin(phase*1.5)*sin(PI*q)
			pcm.encode_s16(2*(j*count+i),int(sample*12100))
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=pcm
	samples[id]=wav
	return wav

static func energy_sound(key:String) -> AudioStreamWAV:
	# Original sci-fi synthesis, not sampled or modeled on a physical weapon.
	var variant=ENERGY_SOUNDS.find(key)
	var rate=22050
	var count=roundi(rate*[.18,.25,.34,.22,.35][variant])
	var base=[480.0,730.0,225.0,920.0,320.0][variant]
	var pcm=PackedByteArray()
	pcm.resize(count*2)
	var rng=RandomNumberGenerator.new()
	rng.seed=746+variant
	var phase=0.0
	for i in count:
		var u=float(i)/count
		phase+=TAU*base*(1.0+.9*(1-u)*(1-u))/rate
		var env=minf(1,u*95)*pow(1-u,2.2)
		var shimmer=sin(phase+sin(phase*.31)*1.7)
		var tone=.52*shimmer+.18*sin(phase*.48)+.14*sin(phase*2.7)+rng.randf_range(-.09,.09)
		if variant==3: tone=(sin(phase*1.8)*.4+sin(phase*.73)*.22)*sin(u*PI)
		if variant==4: tone*=.35+.65*pow(sin(u*PI*3),2)
		pcm.encode_s16(i*2,clampi(roundi(tone*env*24500),-32767,32767))
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=pcm
	return wav

static func load_file(path:String):
	match path.trim_suffix(".bytes").get_extension().to_lower():
		"wav": return AudioStreamWAV.load_from_file(path)
		"ogg": return AudioStreamOggVorbis.load_from_file(path)
		"mp3": return AudioStreamMP3.load_from_file(path)
	return null

func _exit_tree():
	for node in get_children():
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D: node.stop()

func sound(key):
	if project.audio.has(key):
		var path=Library.resolve(project.audio[key],folder)
		if not samples.has(path): samples[path]=load_file(path)
		if samples[path]: return samples[path]
	return synth(key,int(project.tempo))

func music(key):
	if is_instance_valid(bg):
		bg.stop()
		bg.queue_free()
		bg=null
	if key: play(key)

func play(key:String,pos=null):
	var player=AudioStreamPlayer3D.new() if pos!=null else AudioStreamPlayer.new()
	add_child(player)
	if pos!=null:
		player.global_position=pos
		player.unit_size=9
	player.stream=sound(key)
	player.volume_db=linear_to_db(project.volume*(.37 if key in MUSIC else .93))
	if key in MUSIC:
		if key!="motor": bg=player
		player.finished.connect(player.play)
	else: player.finished.connect(player.queue_free)
	player.play()
	return player
