# SPDX-License-Identifier: GPL-3.0-or-later
"""Blender 4.3+ fixed generator. Original generated geometry is CC0-1.0.
The editor supplies one bounded data record. No .blend, Python, or asset paths in it.
"""
from math import sin, cos, tau, pi, sqrt, isfinite
from pathlib import Path
from random import Random
import hashlib
import json
import sys
import re
import bpy
from mathutils import Vector

KINDS = ("Clásico", "Deportivo", "Hotel", "Torre", "Casa", "Árbol", "Pino",
         "Montaña", "Volcán", "Farola", "Señal", "Banco", "Carretera", "Acera")
PALETTE = {"Paint": ("eeeeee", .21, .57), "Glass": ("213b52", .105, .46),
           "Chrome": ("c5cfda", .225, .81), "Tyres": ("171b26", .72, .07),
           "Leather": ("493b35", .65, 0), "Brake": ("fc1428", .23, .1, 2.8),
           "Light": ("ffebbc", .35, 0, 2.1), "Sport": ("222633", .24, .6),
           "Trim": ("e7dac0", .72, .08), "Windows": ("233854", .18, .48),
           "Frame": ("354050", .49, .48), "Glow": ("ffc573", .41, .02, 1.13),
           "Bark": ("664e38", .92, 0), "Road": ("353942", .8, .07)}
parts = {}


def section(key):
    return parts.setdefault(key, ([], []))


def mesh(key, vs, fs):
    vertices, faces = section(key)
    n = len(vertices)
    vertices.extend(vs)
    faces.extend([n+i for i in f] for f in fs)


def loft(key, rings, closed=True):
    m = len(rings[0])
    n = len(rings)
    faces = [[i*m+j, i*m+(j+1)%m, (i+1)*m+(j+1)%m, (i+1)*m+j]
             for i in range(n-1) for j in range(m)]
    if closed:
        faces += [list(reversed(range(m))), list(range((n-1)*m, n*m))]
    mesh(key, sum(rings, []), faces)


def box(k, x, y, z, w, d, h):
    loft(k, [[(x+a*w/2, y+b*d/2, zz) for a, b in ((-1,-1),(1,-1),(1,1),(-1,1))]
             for zz in (z-h/2, z+h/2)])


def rod(k, start, end, r, sides=8, taper=1):
    a, b = Vector(start), Vector(end)
    axis = (b-a).normalized()
    e = axis.orthogonal().normalized()*r
    f = axis.cross(e)
    loft(k, [[tuple(c+mul*(e*cos(tau*i/sides)+f*sin(tau*i/sides))) for i in range(sides)]
             for c, mul in ((a,1),(b,taper))])


def car(gt, high):
    # Cross-sections along the wheelbase. Rear is -Y (Godot +Z).
    def body(k, rows):
        rings = []
        for y, w, low, top in rows:
            rings.append([(x*w,y,low+(top-low)*z) for x,z in
                          [(-.83,.01),(-.98,.15),(-1,.65),(-.94,.91),(-.8,1),
                           (0,1.025),(.8,1),(.94,.91),(1,.65),(.98,.15),(.83,.01)]])
        loft(k,rings)
    h = .87 if gt else .98
    body("Paint",[(-2.23,.77,.39,h-.15),(-2.1,.96,.25,h),(-1.43,1,.23,h+.04),
                  (-.91,.955,.24,h),(.6,.945,.24,h-.02),(1.35,.995,.23,h-.04),
                  (2.02,.89,.27,h-.14),(2.21,.79,.31,h-.29)])
    roof = 1.32 if gt else 1.53
    rear = -1.66 if gt else -1.28
    top = -.63 if gt else -.77
    def cabin(k, rows):
        loft(k, [[(-w,y,lo),(-w*.96,y,z-.045),(-w*.8,y,z),(0,y,z+.03),
                  (w*.8,y,z),(w*.96,y,z-.045),(w,y,lo)] for y,w,lo,z in rows])
    cabin("Glass",[(rear,.86,h-.12,h+.04),(top,.734,h-.12,roof-.01),
                   (.29,.71,h-.1,roof-.018),(1.12,.87,h-.12,h+.01)])
    cabin("Paint",[(top-.04,.715,roof-.048,roof+.003),(-.23,.74,roof-.05,roof+.031),
                   (.32,.708,roof-.05,roof)])
    box("Tyres",0,0,.241,1.75,3.89,.18)
    box("Leather",0,.61,h-.14,1.54,.35,.23)
    for s in (-1,1):
        box("Leather",s*.4,-.23,h,.51,.22,.58)
        box("Leather",s*.4,-.25,h+.28,.31,.15,.21)
        for y,b,r in ((rear,top,.071),(.99,.3,.044),(-.39,-.34,.048)):
            rod("Paint" if y!=-.39 else "Tyres",(s*.854,y,h-.027),
                (s*.68,b,roof-.02),r,6)
        rod("Chrome",(s*.91,-1.36,h-.017),(s*.899,1.09,h-.043),.022)
        box("Chrome",s*.958,-.44,h-.134,.034,.235,.034)
        box("Paint",s*.985,.67,h+.045,.27,.16,.113)
        box("Glass",s*1.022,.582,h+.047,.17,.016,.078)
        box("Tyres",s*.935,0,.28,.074,2.17,.08)
        for y in (-1.42,1.37):
            n = 24 if high else 12
            def hub(k,x,u,r):
                rod(k,(s*x,y,.391),(s*u,y,.391),r,n)
            hub("Tyres",.794,1.016,.391)
            hub("Chrome",1.017,1.03,.269)
            hub("Tyres",1.03,1.034,.226)
            hub("Chrome",1.034,1.053,.079)
            for j in range(8 if high else 5):
                t=tau*j/(8 if high else 5)
                rod("Chrome",(s*1.037,y,.391),(s*1.042,y+.246*cos(t),.391+.246*sin(t)),.024,4)
            arch=[]
            for j in range(n//2+1):
                t=pi*j/(n//2)
                arch.append([(s*x,y+r*cos(t),.391+r*sin(t)) for x,r in
                             ((.933,.399),(1.025,.399),(1.014,.452),(.926,.467))])
            loft("Paint",arch)
        # Rear fascia, recessed lenses and twin exhaust tips.
        box("Tyres",s*.517,-2.216,h-.273,.595,.098,.195)
        for z in (h-.305,h-.241):
            box("Brake",s*.51,-2.272,z,.517,.019,.031)
        box("Light",s*.723,-2.28,h-.27,.051,.017,.11)
        box("Light",s*.57,2.19,h-.378,.41,.075,.097)
        rod("Chrome",(s*.614,-2.09,.31),(s*.614,-2.279,.31),.087,14)
        rod("Tyres",(s*.614,-2.28,.31),(s*.614,-2.291,.31),.061,14)
        box("Sport",s*.486,-1.922,h+.134,.053,.2,.27)
    box("Sport",0,-1.96,h+.258,1.89,.29,.065)
    box("Chrome",0,-2.22,h-.377,1.75,.075,.052)
    box("Tyres",0,-2.2,.372,1.39,.123,.178)
    box("Trim",0,-2.275,.431,.43,.022,.13)
    for i in range(6):
        box("Tyres",(i-2.5)*.055,-2.288,.431,.028,.008,.065)
    for i in range(3):
        box("Chrome",0,2.203,.362+i*.053,.78,.045,.02)
    if gt:
        for j in range(4):
            box("Tyres",0,-1.32+.12*j,h+.212+.05*j,1.42,.09,.025)


def facade(n, kind, high):
    house = kind=="Casa"
    if house: n=min(n,3)
    w = 9.6 if house else 12.1
    height=3.08*n
    box("Paint",0,0,height/2,w,8,height)
    box("Frame",0,0,.18,w+.5,8.6,.36)
    for z in [height+.07, height+.29, 3.03]:
        box("Trim",0,0,z,w+.83,8.85,.18)
    if house:
        loft("Bark", [[(-w*.57,y,height+.34),(0,y,height+2.53),(w*.57,y,height+.34)]
                      for y in (-4.62,4.62)])
        for s in (-1,1):
            rod("Trim",(0,-4.66,height+2.54),(s*w*.57,-4.66,height+.35),.089)
        box("Paint",3,1,height+1.3,.7,.8,2.7)
    else:
        box("Frame",-1,.5,height+1.01,5,4,1.39)
        rod("Frame",(2,2,height),(2,2,height+3.7),.085)
        box("Brake",2,2,height+3.72,.13,.13,.16)
    count=3 if house else 5
    for i in range(n):
        z=i*3.08+1.68
        if i: box("Trim",0,-4.13,z-1.42,w+.2,.42,.184)
        for j in range(count):
            x=(j-(count-1)/2)*(w/count)
            door=i==0 and j==count//2
            width=1.77 if not house or door else 1.54
            box("Frame",x,-4.068,z-.21,width+.19,.17,2.21 if not door else 2.88)
            box("Glow" if rng.random()<.33 or door else "Windows",x,-4.17,z-.189,
                width,.08,1.92 if not door else 2.58)
            if high or door:
                box("Frame",x,-4.244,z-.19,.061,.085,2.11 if not door else 2.61)
                box("Frame",x,-4.246,z+.36,width,.091,.061)
            if door:
                for k in range(3): box("Trim",0,-4.75,.051+k*.115,2.6,1.65-.47*k,.13)
                for s in (-1,1): box("Chrome",s*.15,-4.314,1.31,.053,.1,.47)
            elif kind=="Hotel" and i%2==1:
                box("Trim",x,-4.49,z-1.391,2.23,1.16,.13)
                box("Frame",x,-5,z-.55,2.22,.09,.08)
                for off in (-1,0,1): box("Frame",x+off,-5,z-.96,.066,.074,.826)
        for s in (-1,1):
            for j in range(3):
                box("Windows" if rng.random()<.74 else "Glow",s*(w/2+.048),
                    (j-1)*2.47,z-.16,.107,1.83,1.87)
    for s in (-1,1):
        box("Trim",s*(w/2-.144),-4.08,height/2,.31,.52,height)
        box("Frame",s*1.88,-5.22,1.4,.19,.19,2.8)
    box("Frame",0,-4.91,2.791,4.48,2.03,.201)
    box("Light",0,-5.912,2.72,4.36,.061,.067)


def landscape(kind, high):
    tree=kind in ("Árbol","Pino")
    if tree:
        rod("Bark",(0,0,0),(.1,0,5.67),.29,9,.28)
        for i in range(12 if high else 7):
            t=i*2.4
            r=1.32-.077*i
            x,y,z=r*cos(t),r*sin(t),3.26+i*.218
            rod("Bark",(0,0,z-1.42),(x,y,z),.107,6,.48)
            rings=[]
            size=1.56-.05*i
            for h,u in ((-.83,.25),(-.24,.94),(.44,.9),(1.11,.09)):
                rings.append([(x+u*size*cos(k*tau/8)*rng.uniform(.74,1.21),
                               y+u*size*sin(k*tau/8),z+h*size+rng.uniform(-.13,.13))
                              for k in range(8)])
            if kind=="Pino":
                rod("Paint" if i%2 else "Shade",(0,0,z-1.21),(0,0,z+2.15),
                    r*1.66,10,.08)
            else: loft("Paint" if i%3 else "Shade",rings)
    else:
        volcano=kind=="Volcán"
        n=36 if high else 18
        rows=[]
        for i in range(9):
            ring=[]
            for j in range(n):
                t=tau*j/n
                r=(23-2.49*i)*(1+.19*sin(t*7)+rng.uniform(-.12,.12))
                ring.append((r*cos(t)+i*.48,r*sin(t),i*(3.6 if volcano else 2.5)-1.1+rng.uniform(-1.25,1.25)))
            rows.append(ring)
        loft("Paint",rows[:8])
        loft("Brake" if volcano else "Shade",rows[7:])
        if volcano:
            for k in (2,9,13):
                for j in range(2,8): rod("Brake",rows[j][k],rows[j+1][k],.22,5)


def infrastructure(kind, bend, count):
    if kind=="Farola":
        rod("Frame",(0,0,0),(0,0,7.2),.13,10,.56)
        rod("Chrome",(0,0,.04),(0,0,.76),.235,10,.63)
        rod("Frame",(0,0,6.56),(.69,0,7.2),.066)
        box("Frame",1.24,0,7.18,2.66,.21,.127)
        box("Light",2.03,0,7.075,1.21,.38,.116)
    elif kind=="Señal":
        rod("Chrome",(0,0,0),(0,0,2.52),.056)
        rod("Trim",(0,0,2.41),(0,-.11,2.41),.622,8)
        rod("Paint",(0,-.109,2.41),(0,-.153,2.41),.543,8)
        box("Trim",0,-.17,2.41,.797,.054,.169)
    elif kind=="Banco":
        for s in (-1,1):
            box("Frame",s*.78,0,.229,.102,.54,.45)
            box("Frame",s*.78,.29,.664,.101,.085,.674)
        for i in range(4):
            box("Paint",0,i*.15-.225,.47,2,.12,.08)
            box("Paint",0,.241,.605+.127*i,2,.082,.102)
    else:
        def point(x,t,z):
            a=bend*pi/180
            if abs(a)<.001: return (x,t*20,z)
            return (20/a*(1-cos(t*a))+x*cos(t*a),(20/a-x)*sin(t*a),z)
        def strip(key,l,r,z,dashed=False):
            for i in range(count):
                if dashed and i%4>1: continue
                mesh(key,[point(x,t/count,z) for x,t in [(l,i),(r,i),(r,i+1),(l,i+1)]],[[0,1,2,3]])
        if kind=="Acera":
            strip("Trim",-1,1,.12)
            strip("Paint",-.99,-.82,.126,True)
        else:
            strip("Road",-4,4,0)
            for x in (-3.71,3.71): strip("Trim",x,x+.117,.013)
            strip("Paint",-.08,.08,.014,True)


def export(path, scale):
    for key,(vertices,faces) in parts.items():
        data=bpy.data.meshes.new(key)
        data.from_pydata([tuple(x*scale for x in v) for v in vertices],[],faces)
        data.update()
        uv=data.uv_layers.new(name="UVMap")
        for face in data.polygons:
            axis=max(range(3),key=lambda a: abs(face.normal[a]))
            for li in face.loop_indices:
                v=data.vertices[data.loops[li].vertex_index].co
                uv.data[li].uv=(v[(axis+1)%3]/2,v[(axis+2)%3]/2)
        obj=bpy.data.objects.new(key,data)
        bpy.context.collection.objects.link(obj)
        mat=bpy.data.materials.new(key)
        mat.use_nodes=True
        spec=PALETTE[key]
        rgba=tuple((int(spec[0][i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
        bs=mat.node_tree.nodes.get("Principled BSDF").inputs
        bs["Base Color"].default_value=rgba
        bs["Roughness"].default_value=spec[1]
        bs["Metallic"].default_value=spec[2]
        if len(spec)>3:
            bs["Emission Color"].default_value=rgba
            bs["Emission Strength"].default_value=spec[3]
        data.materials.append(mat)
    bpy.ops.export_scene.gltf(filepath=str(path),export_format="GLB",export_yup=True,
                              export_animations=False,export_extras=False,export_cameras=False)



# Declarative composition: all lengths are metres, Y is up in Godot.
SHAPES = ("box", "cylinder", "cone", "sphere", "brick_wall", "stairs")
SURFACES = {"brick": (.88, 0), "concrete": (.82, 0), "metal": (.27, .82),
            "wood": (.7, 0), "glass": (.16, .2), "plastic": (.38, 0),
            "energy": (.25, .15, 2.5), "stone": (.95, 0)}
ROLES = ("sólido", "adorno", "edificio", "puente")
FIELDS = {"shape", "at", "size", "color", "material", "copies", "step"}


def rounded(v):
    return int(v + .5)


def step_count(p):
    return max(2, min(12, rounded(p["size"][1]/.18)))


def brick_counts(p):
    w,h,_ = p["size"]
    return max(1,min(64,rounded(w/.24))), max(1,min(48,rounded(h/.085)))


def validate_composition(recipe):
    if set(recipe) != {"kind","label","role","parts"} or recipe["kind"] != "Composición":
        raise ValueError("Invalid composition fields")
    if not isinstance(recipe["label"],str) or not recipe["label"].strip() or len(recipe["label"])>80 or recipe["role"] not in ROLES:
        raise ValueError("Invalid model name or role")
    items = recipe["parts"]
    if not isinstance(items,list) or not 1<=len(items)<=12:
        raise ValueError("Invalid parts")
    total = cost = colliders = 0
    for p in items:
        if not isinstance(p,dict) or set(p)!=FIELDS or p["shape"] not in SHAPES or p["material"] not in SURFACES:
            raise ValueError("Invalid part")
        if not isinstance(p["color"],str) or not re.fullmatch(r"#[0-9a-fA-F]{6}",p["color"]):
            raise ValueError("Invalid color")
        for key,lo,hi in (("at",-80,80),("size",.05,40),("step",-40,40)):
            v=p[key]
            if not isinstance(v,list) or len(v)!=3 or any(type(x) not in (int,float) or not isfinite(x) or not lo<=x<=hi for x in v):
                raise ValueError("Invalid dimensions")
        n=p["copies"]
        if type(n) not in (int,float) or not isfinite(n) or not 1<=n<=12 or int(n)!=n:
            raise ValueError("Invalid repetition")
        n=int(n)
        total+=n
        for i in (0,n-1):
            for axis in range(3):
                center=p["at"][axis]+p["step"][axis]*i
                if abs(center)+p["size"][axis]>120 or (axis==1 and center<0):
                    raise ValueError("Part out of bounds")
        cols,rows=brick_counts(p)
        units=(cols+1)*rows+1 if p["shape"]=="brick_wall" else step_count(p) if p["shape"]=="stairs" else 1
        cost+=units*n
        colliders+=(step_count(p) if p["shape"]=="stairs" else 1)*n
        if total>48 or cost>6000 or colliders>128:
            raise ValueError("Geometry budget exceeded")


def composition(recipe):
    validate_composition(recipe)
    for idx,p in enumerate(recipe["parts"]):
        key=f"Part_{idx}"
        color=p["color"][1:]
        PALETTE[key]=(color,*SURFACES[p["material"]])
        w,h,d=p["size"]
        for i in range(int(p["copies"])):
            x,y,z=(p["at"][j]+i*p["step"][j] for j in range(3))
            # Blender Z-up, converted by the GLB exporter to Godot Y-up.
            cy=-z
            shape=p["shape"]
            if shape=="box":
                box(key,x,cy,y+h/2,w,d,h)
            elif shape=="stairs":
                n=step_count(p)
                for j in range(n):
                    height=h*(j+1)/n
                    box(key,x,cy+d/2-d*(j+.5)/n,y+height/2,w,d/n,height)
            elif shape=="brick_wall":
                cols,rows=brick_counts(p)
                bw,bh=w/cols,h/rows
                gap=min(.012,bw*.09,bh*.12,d*.1)
                mortar=key+"_Mortar"
                PALETTE[mortar]=("a59b8e",.92,0)
                box(mortar,x,cy,y+h/2,w,max(.03,d-gap*2),h)
                base=tuple(int(color[k:k+2],16) for k in (0,2,4))
                for variant,factor in enumerate((.83,.91,1,1.07,1.14)):
                    rgb="".join(f"{min(255,rounded(c*factor)):02x}" for c in base)
                    PALETTE[key+f"_Brick{variant}"]=(rgb,.86,0)
                for row in range(rows):
                    shift=.5*bw if row%2 else 0
                    for col in range(-1,cols):
                        left=max(-w/2,-w/2+col*bw+shift)
                        right=min(w/2,-w/2+(col+1)*bw+shift)
                        if right-left<=gap: continue
                        mat=key+f"_Brick{(row*17+col*7+i)%5}"
                        box(mat,x+(left+right)/2,cy,y+(row+.5)*bh,right-left-gap,d,bh-gap)
            else:
                # Lathe surfaces are elliptical in X/depth. Rings use fixed bounded tessellation.
                if shape=="sphere":
                    profile=[(h*j/12,max(.001,sin(pi*j/12))) for j in range(13)]
                    profile=[(h*(1-cos(pi*j/12))/2,r) for j,(_,r) in enumerate(profile)]
                elif shape=="cone":
                    profile=[(0,1),(h,.001)]
                else:
                    profile=[(0,1),(h,1)]
                rings=[[(x+w*.5*r*cos(tau*j/24),cy+d*.5*r*sin(tau*j/24),y+height)
                        for j in range(24)] for height,r in profile]
                loft(key,rings)


def generate(recipe, output):
    global rng
    if recipe.get("kind") == "Composición":
        validate_composition(recipe)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        parts.clear()
        composition(recipe)
        export(output,1)
        return
    if set(recipe)!={"kind","color","floors","scale","bend","high"}:
        raise ValueError("Campos inesperados")
    kind=recipe["kind"]
    color=recipe["color"]
    if kind not in KINDS or not re.fullmatch("#[0-9A-Fa-f]{6}",color) or type(recipe["high"]) is not bool:
        raise ValueError("Tipo o aspecto incorrecto")
    for field,lo,hi in [("floors",1,12),("scale",.25,3),("bend",-90,90)]:
        v=recipe[field]
        if type(v) not in (int,float) or not isfinite(v) or not lo<=v<=hi:
            raise ValueError("Parámetro fuera de rango")
    if int(recipe["floors"])!=recipe["floors"]: raise ValueError("Plantas enteras")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts.clear()
    rng=Random(78219)
    high=recipe["high"]
    PALETTE["Paint"]=(color[1:],.22,.56) if kind in KINDS[:2] else (color[1:],.78,0)
    PALETTE["Shade"]=("214630" if kind in KINDS[5:7] else "718852",.93,0)
    if kind in KINDS[:2]: car(kind=="Deportivo",high)
    elif kind in KINDS[2:5]: facade(int(recipe["floors"]),kind,high)
    elif kind in KINDS[5:9]: landscape(kind,high)
    else: infrastructure(kind,recipe["bend"],32 if high else 12)
    export(output,recipe["scale"])


def build_kit(dest):
    kit={}
    for src in ("kit","roadkit"):
        kit.update(json.loads((dest/(src+".json")).read_text(encoding="utf8")))
    result={}
    for key,kind,color,n in [("classic",0,"23a5b4",1),("coupe",1,"c82238",1),
                             ("hotel",2,"be6951",5),("tower",3,"527997",9),
                             ("cabana",4,"ddb16a",2),("roble",5,"7baa37",1),
                             ("cedro",6,"458450",1),("hill",7,"546d3b",1),
                             ("volcan",8,"53434b",1),("lamp",9,"ceced2",1)]:
        p=dict(kind=KINDS[kind],color="#"+color,floors=n,scale=1,bend=0,high=True)
        target=dest/("ng_"+key+".glb")
        generate(p,target)
        result[key]=dict(kit[key],file=target.name,recipe=p,version="2",
                         sha256=hashlib.sha256(target.read_bytes()).hexdigest(),
                         tags=kit[key]["tags"]+" "+p["kind"]+" Blender PBR UV")
    (dest/"avenue.json").write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n",encoding="utf8")


if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:]
    if args[0]=="--kit": build_kit(Path(args[1]))
    else: generate(json.loads(Path(args[0]).read_text(encoding="utf8")),Path(args[1]))
