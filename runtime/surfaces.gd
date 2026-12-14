extends RefCounted
const C=preload("res://runtime/capsules.gd")
## UV uses real metres along a road. UV2.x tags the surface, avoiding a draw per lane.
const ROAD="""
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float wet = 0.0;
uniform float grain = 0.69;
uniform float night = 0.0;
uniform float lane = 0.0;
uniform float zcar = 0.0;
uniform bool global_uv=false;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float rnd(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	vec2 i=floor(p);
	return mix(mix(rnd(i),rnd(i+vec2(1,0)),f.x),mix(rnd(i+vec2(0,1)),rnd(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=global_uv?world.xz:UV;
	float kind=global_uv?1.:UV2.x;
	vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float grit=rnd(floor(p*47.));
	float fleck=field(p*7.);
	float grain_lod=1.-smoothstep(10.,46.,length(VERTEX));
	float n=(grit-.5)*grain_lod+(fleck-.5)*.65;
	float h=field(p*vec2(.47,.23))+.23*field(p*2.);
	float puddle=wet*smoothstep(.46,.81,h);
	METALLIC=0.;
	ROUGHNESS=.84;
	if(kind<.5){
		base*=.75+.44*h+.28*n;
	}else if(kind<1.5){
		base=vec3(.065,.076,.095)*(.52+.54*h+.48*n);
		float tire=smoothstep(.12,.42,abs(abs(mod(p.x+2.,4.)-2.)-.9));
		base*=.81+.19*tire;
		base*=mix(1.,.42,wet);
		ROUGHNESS=mix(grain,.09,.36*wet+.64*puddle);
		METALLIC=.14*wet;
		AO=.72+.28*fleck;
		float r=wet*night;
		if(r>.01){
			vec2 q=p+vec2(n*.32+sin(p.y*9.)*.036,0.);
			float pool=.26+.74*puddle;
			float stripe=exp(-abs(abs(q.x)-4.62)*1.65)+.36*exp(-abs(abs(q.x)-2.3)*1.8);
			float lamps=pow(.5+.5*cos(q.y*.349),3.);
			vec3 li=mix(vec3(1.,.31,.062),vec3(.08,.58,1.),step(0.,q.x));
			EMISSION=li*stripe*(.32+lamps)*(.55+fleck)*pool*r;
			float gap=zcar-p.y;
			float stop=exp(-3.6*abs(abs(q.x-lane)-.67))*smoothstep(1.75,2.3,gap)*(1.-smoothstep(2.4,6.6,gap));
			EMISSION+=vec3(1.,.028,.008)*stop*r*pool;
		}
		vec3 wave=vec3(n,.0,grit-.5)*(.095-.08*puddle);
		NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(wave,0.)).xyz);
	}else if(kind<2.5){
		base*=.9+n*.25;
		ROUGHNESS=.53-.31*wet;
		EMISSION=base*(.045+.18*night);
	}else{
		vec2 edge=abs(fract(p*vec2(.92,.72))-.5);
		float seams=1.-smoothstep(.469,.499,max(edge.x,edge.y));
		base*=(.56+.44*seams)*(.83+fleck*.2+n*.19);
		ROUGHNESS=.83-.56*wet;
	}
	ALBEDO=base;
}
"""
const WATER="""
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform float wave=1.0;
uniform float shore=10.5;
uniform bool coast=false;
varying vec3 world;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	if(coast){VERTEX.y+=sin(world.z*.7+TIME*1.4)*.067*wave;}
}
void fragment(){
	vec2 p=world.xz;
	float t=TIME*.82;
	float sw=sin(dot(p,vec2(1.1,.59))+t)*.34+sin(dot(p,vec2(.92,-1.71))-t)*.29;
	float chop=sin(p.x*3.9+sw*5.+p.y*3.-t*1.7)*sin(p.y*5.21+sw*3.+t);
	float farwater=coast?smoothstep(shore,shore+23.,UV.x+sw*1.5):.26;
	float foam=coast?1.-smoothstep(.0,.82,abs(UV.x-shore-1.4-sw*.82-sin(t*2.)*.58+chop*.27)):0.;
	vec3 normal=normalize(vec3(sw*.15*wave,1.,chop*.047*wave));
	NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
	float fresnel=pow(1.-max(0.,dot(NORMAL,VIEW)),4.);
	ALBEDO=mix(vec3(.015,.52,.55),vec3(.006,.09,.24),farwater)+vec3(foam*.64);
	EMISSION=vec3(.005,.094,.115)*(1.-farwater)+vec3(.35,.72,.93)*(.23*fresnel+foam*.47+pow(abs(chop),12.)*.24);
	ROUGHNESS=.14+abs(chop)*.15;
	METALLIC=.18;
	ALPHA=.79+.19*fresnel;
}
"""
static func shader(code):
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=code
	return m

static func asphalt(a,flat=false):
	var mat=shader(ROAD)
	mat.set_shader_parameter("grain",C.read(a,"surface",.72))
	mat.set_shader_parameter("wet",C.read(a,"wet",0))
	mat.set_shader_parameter("global_uv",flat)
	mat.set_shader_parameter("night",float(C.read(a,"light",15)>18 or C.read(a,"light",15)<6))
	return mat

static func sea(a,coast=false):
	var mat=shader(WATER)
	mat.set_shader_parameter("wave",C.read(a,"water",1))
	mat.set_shader_parameter("coast",coast)
	mat.set_shader_parameter("shore",a.road_width*.5+4)
	return mat
