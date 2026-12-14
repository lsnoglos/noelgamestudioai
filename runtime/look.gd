extends Node3D
## One lighting rig shared by the editor, adventure game and road renderer.
const C=preload("res://runtime/capsules.gd")
const Q=preload("res://runtime/quality.gd")
var env
var sun
var area
var settings
var hour=15.0
var clock=0.0
var rain
var cycle=0.0
var increment=0.0
var dark=0.0
var current=""
var textures={}
var background_audio
var audible=false

static func panorama(name):
	var file="res://assets/"+name+"_hdr.png"
	if FileAccess.file_exists(file+".bytes"): file+=".bytes"
	if not FileAccess.file_exists(file): return null
	var encoded=Image.new()
	if encoded.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK or encoded.get_size()!=Vector2i(512,256): return null
	encoded.convert(Image.FORMAT_RGBA8)
	var img=Image.create_from_data(512,256,false,Image.FORMAT_RGBE9995,encoded.get_data())
	return ImageTexture.create_from_image(img)

func setup(d,a,environment,light,playing):
	env=environment
	sun=light
	settings=d.graphics
	area=a
	if not settings.has("profile") and not a.get("capsules"):
		set_process(false)
		return
	hour=C.read(a,"light",22 if a.get("environment")=="Noche" else 15)
	cycle=C.read(a,"cycle",0)
	var forward=RenderingServer.get_current_rendering_method()=="forward_plus"
	var hdr=RenderingServer.get_current_rendering_method()!="gl_compatibility"
	env.tonemap_mode=[Environment.TONE_MAPPER_LINEAR,Environment.TONE_MAPPER_FILMIC,Environment.TONE_MAPPER_ACES,Environment.TONE_MAPPER_AGX][Q.TONES.find(settings.get("tone","Filmic"))]
	env.tonemap_exposure=settings.get("exposure",1.1)
	env.adjustment_enabled=true
	env.adjustment_contrast=settings.get("contrast",1.04)
	env.adjustment_saturation=settings.get("saturation",1.08)
	env.glow_enabled=settings.get("glow",false) and hdr
	if forward:
		env.ssr_enabled=settings.get("ssr",false)
		env.ssao_enabled=settings.get("ssao",false)
		env.sdfgi_enabled=settings.get("gi",false)
		if env.sdfgi_enabled: env.sdfgi_cascades=4
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY if C.read(a,"reflections",1)>0 else Environment.REFLECTION_SOURCE_DISABLED
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	env.sky.radiance_size=Sky.RADIANCE_SIZE_64 if not forward else Sky.RADIANCE_SIZE_128
	sun.shadow_enabled=settings.shadows
	sun.shadow_bias=.042
	sun.shadow_normal_bias=1.35
	sun.directional_shadow_max_distance=46 if not forward else 92
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	update_sun()
	if C.read(a,"rain",0)>0: precipitation()
	if playing and C.read(a,"ambience",0)>0 and d.volume>0: sound(d.volume*C.read(a,"ambience",.5))
	set_process(rain!=null or cycle>0)

func update_sun():
	var phase=sin((hour-6)*PI/12.0)
	dark=1.0-smoothstep(-.19,.3,phase)
	var dusk=(1.0-smoothstep(.05,.5,absf(phase)))*(1-dark)
	var name=settings.get("sky","Automático")
	if name=="Automático": name="Nubes" if phase>.57 else "Ocaso"
	if current!=name:
		current=name
		var key="sky" if name=="Nubes" else "dusk"
		if name!="Procedural" and not key in textures: textures[key]=panorama(key)
		if name=="Procedural" or not textures[key]:
			env.sky.sky_material=ProceduralSkyMaterial.new()
		else:
			var sky=PanoramaSkyMaterial.new()
			sky.panorama=textures[key]
			env.sky.sky_material=sky
	env.background_energy_multiplier=lerpf(.91 if name=="Nubes" else .64,.126,dark)*C.read(area,"reflections",1)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c4dbff").lerp(Color("f8c693"),dusk).lerp(Color("819bdf"),dark)
	env.ambient_light_energy=lerpf(.38,.39,dark)
	env.fog_enabled=true
	env.fog_density=C.read(area,"fog",.0038)
	env.fog_light_color=Color("c5ddfa").lerp(Color("ffc593"),dusk).lerp(Color("29376d"),dark)
	env.fog_sky_affect=.23
	sun.rotation_degrees=Vector3(-maxf(18,absf(phase)*55),-54+(hour-15)*6,0)
	sun.light_color=Color("fff1d5").lerp(Color("ffae64"),dusk).lerp(Color("829eff"),dark)
	sun.light_energy=area.sun*lerpf(.76,.23,dark)

func precipitation():
	rain=CPUParticles3D.new()
	rain.amount=int(1600*settings.get("density",.5)*C.read(area,"rain",.8))
	rain.lifetime=.85
	rain.preprocess=.85
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(11,4,14)
	rain.direction=Vector3(-.15,-1,.04)
	rain.spread=2
	rain.initial_velocity_min=19
	rain.initial_velocity_max=23
	rain.gravity=Vector3(0,-2,0)
	rain.particle_flag_align_y=true
	rain.local_coords=true
	rain.mesh=QuadMesh.new()
	rain.mesh.size=Vector2(.016,.49)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=Color(.71,.86,1,.34)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	rain.mesh.material=mat
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)

func sound(volume):
	var rng=RandomNumberGenerator.new()
	rng.seed=3891
	var clip=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=16000
	var bytes=PackedByteArray()
	bytes.resize(64000)
	var n=0.0
	for i in 32000:
		n=n*.93+rng.randf_range(-.07,.07)
		var drop=rng.randf_range(-.17,.17) if rain else 0.0
		bytes.encode_s16(i*2,int(13000*(n+drop)))
	clip.data=bytes
	clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	clip.loop_end=32000
	background_audio=AudioStreamPlayer.new()
	background_audio.stream=clip
	background_audio.volume_db=linear_to_db(volume)
	add_child(background_audio)
	background_audio.play()

func _process(dt):
	var camera=get_viewport().get_camera_3d()
	if rain and camera:
		rain.global_position=camera.global_position-camera.global_basis.z*11+Vector3.UP*10
	if cycle>0:
		clock+=dt
		if clock>=.25:
			hour=fposmod(hour+24*clock/cycle,24)
			clock=0
			update_sun()
