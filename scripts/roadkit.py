"""Original low-poly road kit. Python standard library. +Y up, car nose toward -Z."""
import hashlib
import json
import math
from pathlib import Path
import struct
from random import Random

base = Path(__file__).resolve().parents[1] / "assets"
models = {}
groups = {}
rng = Random(1979)
pi = math.pi


def face(col, *points, group="Trim"):
    vertices, indices = groups.setdefault(group, ([], []))
    start = len(vertices)
    a,b,c=points[:3]
    u,v=([q[j]-a[j] for j in range(3)] for q in (b,c))
    normal=[u[(j+1)%3]*v[(j+2)%3]-u[(j+2)%3]*v[(j+1)%3] for j in range(3)]
    length=math.sqrt(sum(x*x for x in normal)) or 1
    for xyz in points:
        vertices.append((*xyz, *bytes.fromhex(col), 255, *(127*n/length for n in normal)))
    for i in range(1, len(points)-1):
        indices.extend([start, start+i, start+i+1])


def solid(bottom, top, color, group="Trim"):
    face(color, *bottom, group=group)
    face(color, *top[::-1], group=group)
    for i, point in enumerate(bottom):
        j = (i+1) % len(bottom)
        face(color, point, top[i], top[j], bottom[j], group=group)


def rect(x,y,z,w,d,bevel=0):
    a,b = w/2,d/2
    pts=[(-a,-b),(a,-b),(a,b),(-a,b)] if not bevel else [
        (-a+bevel,-b),(a-bevel,-b),(a,-b+bevel),(a,b-bevel),
        (a-bevel,b),(-a+bevel,b),(-a,b-bevel),(-a,-b+bevel)]
    return [(x+u,y,z+v) for u,v in pts]


def box(x,y,z,w,h,d,color,group="Trim",bevel=0):
    solid(rect(x,y-h/2,z,w,d,bevel),rect(x,y+h/2,z,w,d,bevel),color,group)


def ring(x,y,z,r,n=10):
    return [(x+r*math.cos(i*2*pi/n),y,z+r*math.sin(i*2*pi/n)) for i in range(n)]


def save(key,label,role,tags):
    out={"asset":{"version":"2.0","generator":"Noel Road Kit 1"},"scene":0,
         "scenes":[{"nodes":list(range(len(groups)))}],"nodes":[],"meshes":[],
         "materials":[],"buffers":[],"bufferViews":[],"accessors":[]}
    data=bytearray()
    def field(payload,count,ctype,shape,**params):
        index=len(out["accessors"])
        out["bufferViews"].append(dict(buffer=0,byteOffset=len(data),byteLength=len(payload)))
        data.extend(payload)
        data.extend(bytes(-len(data)%4))
        out["accessors"].append(dict(bufferView=index,count=count,componentType=ctype,type=shape,**params))
        return index
    for i,(name,(verts,idx)) in enumerate(groups.items()):
        pos=field(b''.join(struct.pack('<3f',*v[:3]) for v in verts),len(verts),5126,'VEC3',
                  min=list(map(min,zip(*verts)))[:3],max=list(map(max,zip(*verts)))[:3])
        colors=field(bytes(x for v in verts for x in v[3:7]),len(verts),5121,'VEC4',normalized=True)
        normals=field(b''.join(struct.pack('<3f',*(x/127 for x in v[7:])) for v in verts),len(verts),5126,'VEC3')
        attr={"POSITION":pos,"COLOR_0":colors,"NORMAL":normals}
        if name=="Paint":
            attr["TEXCOORD_0"]=field(b"".join(struct.pack("<ff",v[0]*.4+v[1],v[2]*.37+v[1]) for v in verts),len(verts),5126,"VEC2")
        ind=field(struct.pack('<%dH'%len(idx),*idx),len(idx),5123,'SCALAR')
        out["materials"].append({"name":name,"doubleSided":True,"pbrMetallicRoughness":{"roughnessFactor":.27 if name=="Glass" else .7,"metallicFactor":.16}})
        out["nodes"].append(dict(name=name,mesh=i))
        out["meshes"].append(dict(name=name,primitives=[dict(attributes=attr,indices=ind,material=i)]))
    out["buffers"].append({"byteLength":len(data)})
    header=json.dumps(out,separators=(',',':')).encode()
    header+=b' '*(-len(header)%4)
    blob=struct.pack('<4s4I4s',b'glTF',2,28+len(data)+len(header),len(header),0x4e4f534a,header[:4])+header[4:]+struct.pack('<I4s',len(data),b'BIN\0')+data
    (base/(key+'.glb')).write_bytes(blob)
    models[key]=dict(file=key+'.glb',sha256=hashlib.sha256(blob).hexdigest(),label=label,role=role,tags=tags,author='Noel Game Studio AI',license='CC0-1.0',version='1')
    groups.clear()


dark='050911'
trim='253546'
steel='97b1bd'
for sport in [False,True]:
    high=1.37 if sport else 1.57
    white='ffffff'
    solid(rect(0,.21,0,1.78,3.91,.19),rect(0,.48,0,1.98,4.15,.16),trim)
    solid(rect(0,.41,0,1.98,4.17,.16),rect(0,.91,0,1.88,4.06,.2),white,"Paint")
    solid(rect(0,.91,0,1.88,4.06,.2),rect(0,1,0,1.76,3.74,.18),white,"Paint")
    solid(rect(0,.99,.2,1.73,2.49,.14),rect(0,high,.26,1.46,1.47,.12),'0d2338','Glass')
    box(0,high,.26,1.51,.09,1.54,white,"Paint",.13)
    for side in (-1,1):
        box(.816*side,(1+high)/2,.25,.14,high-1,.12,trim)
        box(.988*side,.565,0,.025,.045,3.74,trim)
        box(1.015*side,1.02,-.815,.26,.13,.19,trim,bevel=.05)
        box(.96*side,.82,.14,.034,.045,.2,steel)
        for z in (-1.27,1.27):
            for r,low,high_x,col in [(.365,.72,1.048,dark),(.224,1.049,1.063,steel),(.15,1.064,1.074,trim),(.06,1.075,1.08,steel)]:
                def sidewall(at): return [(side*at,.37+y,z+x) for x,_,y in ring(0,0,0,r,12)]
                solid(sidewall(low),sidewall(high_x),col)
        box(.61*side,.755,2.043,.55,.211,.066,dark)
        box(.61*side,.76,2.087,.48,.147,.045,'ff0908')
        box(.48*side,.752,2.113,.145,.08,.02,'fff2b5')
        box(.625*side,.708,-2.04,.48,.207,.09,'fffddd')
        box(.52*side,.26,2.05,.19,.11,.16,steel)
        box(.62*side,1.1,1.74,.09,.25,.17,trim,'Sport')
    box(0,1.232,1.74,2.03,.086,.32,trim,'Sport')
    box(0,.438,2.09,1.82,.127,.14,steel,bevel=.05)
    box(0,.635,2.1,.52,.211,.04,'ffdd88')
    for j in range(6): box(-.18+j*.072,.64,2.129,.037,.105,.02,dark)
    box(0,.656,-2.085,.72,.228,.035,trim)
    for j in range(3): box(0,.62+j*.05,-2.112,.62,.013,.022,steel)
    save('coupe' if sport else 'classic','Cometa GT' if sport else 'Clásico 79','adorno','coche automóvil vehículo conducible tráfico')

for stories in (4,7):
    brick='a55339' if stories==4 else '536778'
    h=stories*2.8
    box(0,h/2,0,9,h,9,brick,bevel=.72)
    for j in range(stories):
        y=1.5+j*2.8
        for side in (-1,1):
            for slot in [-2.55,0,2.55]:
                col=rng.choice(['142d45','224264','ffc25b','234262'])
                box(side*4.51,y,slot,.07,1.55,1.98,col)
                box(slot,y,side*4.51,1.98,1.55,.07,col)
        box(0,y+1.18,0,9.38,.14,9.38,'caab81',bevel=.63)
    box(0,h+.23,0,9.51,.42,9.51,trim,bevel=.62)
    box(0,h+1.06,0,6,1.51,4,brick)
    box(-2,h+3.5,0,.09,5,.09,trim)
    box(-2,h+6,0,.2,.23,.2,'ff2300')
    save('hotel' if stories==4 else 'tower','Hotel Alameda' if stories==4 else 'Torre Pacífico','edificio','ciudad ventanas edificio')
box(0,3.15,0,.134,6.3,.134,trim)
box(.71,6.28,0,1.61,.115,.14,trim)
box(1.41,6.14,0,.81,.15,.33,'ffeb9b')
box(0,.37,0,.28,.74,.28,trim)
save('lamp','Farola','adorno','alumbrado ciudad poste')
for k,n in [('volcan','Cono volcánico'),('hill','Colina')]:
    prev=ring(0,-1,0,22,13)
    for y,r,col in [(6,14,'393747'),(18,7,'513742'),(21,4,'c6330e'),(19,3,'ff8a17')]:
        nxt=[(x*rng.uniform(.9,1.14),h+rng.random(),z) for x,h,z in ring(0,y,0,r,13)]
        solid(prev,nxt,col if k=='volcan' else '396938')
        prev=nxt
    save(k,n,'adorno','montaña roca paisaje')
box(0,.52,0,.46,.5,1.08,'934520',bevel=.12)
box(0,.88,-.45,.51,.55,.49,'cc7134',bevel=.065)
box(0,.8,-.76,.34,.22,.24,'ffcf89')
box(0,.88,-.89,.17,.11,.06,dark)
box(0,.68,-.37,.51,.104,.56,'b21d1c')
for s in [-1,1]:
    box(s*.13,.977,-.705,.06,.07,.04,dark)
    box(s*.27,.95,-.47,.14,.39,.23,'512411')
    for z in [-.36,.36]: box(s*.13,.18,z,.14,.36,.17,'713617')
box(0,.86,.49,.13,.44,.15,'a85427')
save('pup','Canela','adorno','perro animal cruce')
box(0,.08,0,1.15,.16,1.15,trim)
for i in range(4):
    solid(ring(0,.15+.31*i,0,.52-.114*i),ring(0,.46+.31*i,0,.406-.114*i),'ff5803' if i%2==0 else 'fff8e2')
save('cone','Cono vial','adorno','obstáculo carretera')
(base/'roadkit.json').write_text(json.dumps(models,ensure_ascii=False,indent=2)+'\n')
