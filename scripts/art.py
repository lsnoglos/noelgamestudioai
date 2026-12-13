"""Rebuild the original low-poly kit. Development only: numpy, scipy, trimesh 4.7.4."""
import hashlib
import json
from math import pi, sin, cos
from pathlib import Path
from random import Random
import numpy as np
import trimesh as tm

rng=Random(281)
root=Path(__file__).resolve().parents[1]/'assets'
kit=json.loads((root/'kit.json').read_text())
pieces=[]


def add(mesh,p,color):
    mesh.apply_translation(p)
    mesh.visual.vertex_colors=np.tile([*bytes.fromhex(color),255],(len(mesh.vertices),1))
    pieces.append(mesh)


def timber(p,size,color,tilt=0):
    m=tm.creation.box(size)
    m.apply_transform(tm.transformations.rotation_matrix(tilt,[0,0,1]))
    add(m,p,color)


def form(p,radii,color,detail=1):
    m=tm.creation.icosphere(subdivisions=detail)
    v=m.vertices.copy()
    v[:,0]+=v[:,1]*.18
    v*=np.array([rng.uniform(.78,1.25) for _ in v])[:,None]
    m.vertices=v*radii
    add(m,p,color)


def branch(a,b,r,t,c):
    a,b=np.array(a),np.array(b)
    d=(b-a)/np.linalg.norm(b-a)
    u=np.cross(d,[1,.1,.02])
    u/=np.linalg.norm(u)
    ring=[cos(i*pi/3)*u+sin(i*pi/3)*np.cross(d,u) for i in range(6)]
    hull=tm.convex.convex_hull(np.array([p+rr*q for p,rr in [(a,r),(b,t)] for q in ring]))
    add(hull,[0,0,0],c)


def save(key,label,role,tags,boxes=None):
    mesh=tm.util.concatenate(pieces)
    data=mesh.export(file_type="glb")
    (root/(key+'.glb')).write_bytes(data)
    kit[key]=dict(label=label,role=role,tags=tags,license='CC0-1.0',source='scripts/art.py',author='Noel Game Studio AI',
                  file=key+'.glb',sha256=hashlib.sha256(data).hexdigest(),boxes=boxes or [],faces=len(mesh.faces))
    pieces.clear()


for j,(key,name,col) in enumerate([
    ('cedro','Cedro',['205247','33775b','4b9262','76ac65']),
    ('roble','Roble',['395e47','52834c','81a648','a4bf53']),
    ('ambar','Arce ámbar',['874337','b95631','de8533','f4bc56']),
    ('ceiba','Ceiba',['173e37','25574b','38775a','5c9664'])]):
    h=[7,5.6,5,8][j]
    for i in range(7):
        a=i*2*pi/7
        branch([0,1,0],[.72*cos(a),-.04,.72*sin(a)],.21,.06,'553f30')
    branch([0,0,0],[.12,h*.58,0],.39,.21,'634938')
    branch([.12,h*.5,0],[-.22,h*.92,.17],.23,.06,'705339')
    for i in range(13):
        a=i*2.4
        k=i/13
        r=(1-k*.65)*rng.uniform(1.7,2.6)
        pt=[r*cos(a),h*(.55+.4*k),r*sin(a)]
        branch([0,h*(.26+k*.54),0],pt,.16-.1*k,.05,'6c4d36')
        form(pt,[1.55-k*.3,1.18,1.47-k*.2],col[min(3,int(k*4))])
    form([0,h,.1],[1.45,1,1.38],col[3])
    save(key,name,'árbol','tree forest árbol bosque',[[0,h*.28,0,.63,h*.56,.63]])
for i in range(6):
    form([rng.uniform(-.6,.6),.26,rng.uniform(-.5,.5)],[.48,.5,.51],rng.choice(['407950','478b59','85a343']))
save('mata','Matorral','adorno','bush arbusto')
for i in range(4):
    form([i*.4-.7,.12,0],[.7,.58,.65],rng.choice(['676c73','717679','9ba191']))
save('roca','Peñasco','sólido','rock stone piedra',[[0,.28,0,2,.76,1]])
# The doorway faces +Z. Individual horizontal boards, braces, lintels and two roof slopes.
dark='4c3024'
wood=['875033','965c38','a9683a','87462e']
for i in range(13):
    y=.125+i*.25
    timber((0,y,-3),(8,.246,.25),rng.choice(wood))
    for s in [-1,1]:
        timber((s*3.9,y,0),(.23,.246,6.18),rng.choice(wood))
        if not 4<=i<9:
            timber((s*2.58,y,3),(2.86,.246,.28),rng.choice(wood))
        else:
            for x in [1.48,3.6]:
                timber((s*x,y,3),(.7,.246,.28),rng.choice(wood))
    if i>=10:
        timber((0,y,3),(2.34,.246,.28),dark)
for s in [-1,1]:
    for z in [-3,3]:
        timber((s*3.92,1.6,z),(.39,3.3,.4),dark)
    for x in [1.12,1.8,2.55,3.28]:
        timber((s*x,1.62,3.15),(.12,3.22 if x<1.5 else 1.4,.15),dark)
    for y in [1,1.61,2.25]:
        timber((s*2.55,y,3.15),(1.62,.12,.24),dark)
    for j in range(16):
        timber((s*2.24,4.28,j*.46-3.46),(5.08,.23,.49),rng.choice(['3b4755','364353','454f5b']),-s*.45)
    for j in range(9):
        timber((0,3.31+j*.21,s*3),(max(.2,8-j*.86),.22,.26),rng.choice(wood))
timber((0,5.4,0),(.41,.31,7.7),dark)
for i in range(11):
    timber((-2.6,3.82+i*.19,-1.6),(.81,.19,.84),rng.choice(['837467','9b877c']))
save('cabana','Cabaña abierta','edificio','house casa cabin',[[0,1.6,-3,8,3.2,.26]]+[[s*3.9,1.6,0,.24,3.2,6] for s in [-1,1]]+[[s*2.59,1.6,3,2.86,3.2,.3] for s in [-1,1]])
for i in range(27):
    timber((0,.03,-5.2+i*.4),(4.6,.16,.376),rng.choice(wood))
for s in [-1,1]:
    for z in [-5,-2.5,0,2.5,5]:
        timber((s*2.16,.45,z),(.25,1.65,.25),dark)
    for y in [.56,1.08]:
        timber((s*2.16,y,0),(.16,.14,10.6),'b77840')
save('puente','Puente de tablones','puente','bridge river río',[[0,0,0,4.6,.21,10.8],[-2.16,.65,0,.19,1.1,10.6],[2.16,.65,0,.19,1.1,10.6]])
for s in [-1,1]:
    for i in range(6):
        timber((s*1.6,.25+i*.5,0),(.65,.49,.9),'536574' if i%2 else '677e8a')
    timber((s*1.6,1.55,.47),(.12,2.68,.035),'75f8c8')
for i in range(13):
    a=pi*i/12
    timber((1.6*cos(a),3+1.6*sin(a),0),(.68,.45,.94),'7c959a' if i!=6 else 'ffbe53',a)
for i in range(4):
    timber((0,.03,0),(.17,.06,2.86),'89e9cb',0)
    pieces[-1].apply_transform(tm.transformations.rotation_matrix(pi*i/4,[0,1,0]))
save('arco','Portal de piedra','salida','exit gate meta')
for i in range(3):
    m=tm.creation.torus(major_radius=.35-i*.056,minor_radius=.045,major_sections=20,minor_sections=5)
    m.apply_transform(tm.transformations.rotation_matrix(i*.85,[0,1,0]))
    add(m,[0,1,0],'ffb837')
form([0,1,0],[.18,.24,.15],'ffec96',0)
save('sello','Sello solar','colección','coin collectible moneda')
for face in (-1,1):
    timber((0,.36,face*.24),(.21,.49,.02),'fffde6')
    timber((0,.36,face*.24),(.5,.19,.02),'fffde6')
timber((0,.36,0),(.84,.65,.46),'b73e39')
timber((0,.72,0),(.45,.09,.15),'533d34')
save('cura','Botiquín','salud','health medkit')
(root/'kit.json').write_text(json.dumps(kit,indent=2,ensure_ascii=False)+'\n')
