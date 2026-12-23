# SPDX-License-Identifier: GPL-3.0-or-later
"""Noel Asset Studio. Trusted local builder. No eval/exec or generated imports."""
from pathlib import Path
from math import cos, sin, pi, isfinite, radians
import bpy
from mathutils import Vector, Matrix
import hashlib
import re
import json
import sys
import shutil
import struct

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import noel_model as legacy

PALETTE = dict(slate="283541", brass="d39542", steel="88999d", glow="4ae6d3",
               paint="176b73", enamel="e3d6b7", rubber="17191b", rust="934d30",
               olive="566445", wood="573628", soot="2f2926", stone="cdb998",
               glass="345866", ember="ff5924", leaf="697543", tile="a55035")
TYPES = ("custom","king","tank","robot","stretcher","tree","cathedral","colonial","wreck","knight","zombie","recipe","photo")
VIEWS = {"frente":(0,-1,0),"perfil":(1,0,0),"dorso":(0,1,0),"arriba":(0,0,1),"preview":(4,-7,3)}
mats = {}
def rgb(c):
    return tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)

def material(key):
    if key not in mats:
        m=bpy.data.materials.new(key)
        m.use_nodes=True
        bs=m.node_tree.nodes.get("Principled BSDF")
        c=rgb(PALETTE[key])
        m.diffuse_color=c
        bs.inputs["Base Color"].default_value=c
        bs.inputs["Metallic"].default_value=.72 if key in ("brass","steel","slate") else .08
        bs.inputs["Roughness"].default_value=.22 if key in ("brass","glass","paint") else .68
        if key in ("glow","ember"):
            bs.inputs["Emission Color"].default_value=c
            bs.inputs["Emission Strength"].default_value=2
        if key in ("soot","rust","stone","tile","wood"):
            nodes=m.node_tree.nodes
            noise=nodes.new("ShaderNodeTexNoise")
            noise.inputs["Scale"].default_value=11
            bump=nodes.new("ShaderNodeBump")
            bump.inputs["Strength"].default_value=.23
            bump.inputs["Distance"].default_value=.026
            m.node_tree.links.new(noise.outputs["Fac"],bump.inputs["Height"])
            m.node_tree.links.new(bump.outputs["Normal"],bs.inputs["Normal"])
        mats[key]=m
    return mats[key]

def finish(o,name,key,parent=None,edge=0):
    o.name=name
    o.data.materials.append(material(key))
    if parent: o.parent=parent
    if edge:
        m=o.modifiers.new("Bisel","BEVEL")
        m.width=edge
        m.segments=2
        m.harden_normals=True
    return o

def box(name,p,s,key,parent=None,edge=.035,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o=bpy.context.object
    o.data.transform(Matrix.Diagonal((*s,1)))
    o.rotation_euler=rot
    return finish(o,name,key,parent,min(edge,min(s)*.21))

def rod(name,a,b,r,key,parent=None,r2=None,n=16):
    d=Vector(b)-Vector(a)
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,
                                  depth=d.length,location=(Vector(a)+Vector(b))*.5)
    o=bpy.context.object
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    return finish(o,name,key,parent,min(.014,r*.16))

def orb(name,p,s,key,parent=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,location=p)
    o=bpy.context.object
    o.data.transform(Matrix.Diagonal((*s,1)))
    for f in o.data.polygons: f.use_smooth=True
    return finish(o,name,key,parent)

def joint(name,p,axis,angles,parent=None):
    o=bpy.data.objects.new(name,None)
    bpy.context.collection.objects.link(o)
    o.location=p
    o.parent=parent
    for t,a in zip((1,25,49),angles):
        o.rotation_euler[axis]=radians(a)
        o.keyframe_insert(data_path="rotation_euler",frame=t)
    return o

def lathe(name,p,profile,key,n=48):
    verts=[(r*cos(i*2*pi/n),r*sin(i*2*pi/n),z) for z,r in profile for i in range(n)]
    faces=[]
    for k in range(len(profile)-1):
        for j in range(n):
            a=k*n+j
            b=k*n+(j+1)%n
            faces.append((a,b,b+n,a+n))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))])
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    for f in mesh.polygons: f.use_smooth=True
    o=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(o)
    o.location=p
    return finish(o,name,key)

def king():
    lathe("Cuerpo",(0,0,0),[(0,.42),(.03,.49),(.09,.5),(.12,.47),(.16,.41),(.19,.44),(.24,.41),(.29,.33),(.37,.27),(.5,.2),(.77,.146),(.91,.175),(.94,.25),(.98,.29),(1.03,.27),(1.07,.19),(1.12,.21),(1.32,.302),(1.38,.29),(1.43,.16)],"paint")
    for z,r in [(.11,.48),(.206,.442),(.972,.292),(1.34,.307)]:
        lathe("Filete",(0,0,z),[(0,r*.96),(.011,r),(.029,r),(.038,r*.95)],"brass")
    orb("Remate",(0,0,1.44),(.134,.134,.09),"enamel")
    box("Cruz",(0,0,1.66),(.09,.075,.37),"brass")
    box("Travesaño",(0,0,1.69),(.294,.077,.09),"brass")

def tank():
    box("Chasis",(0,0,.72),(2.35,4.25,.76),"olive",edge=.19)
    box("Coraza",(0,-1.87,1.05),(2.24,.76,.28),"olive",rot=(.29,0,0))
    for s in (-1,1):
        box("Oruga",(s*1.1,0,.47),(.56,4.05,.93),"rubber",edge=.24)
        for i in range(6):
            y=(i-2.5)*.63
            rod("Rodillo",(s*1.31,y,.46),(s*1.42,y,.46),.3,"olive")
            rod("Eje",(s*1.41,y,.46),(s*1.475,y,.46),.116,"slate")
        for i in range(14): box("Banda",(s*1.1,(i-6.5)*.28,.96),(.57,.17,.07),"slate")
        rod("Faro",(s*.79,-2.23,.82),(s*.79,-2.29,.82),.093,"enamel")
    pivot=joint("Torreta",(0,0,1.14),2,(-34,32,-34))
    rod("Anillo",(0,0,0),(0,0,.28),.89,"slate",pivot)
    box("Cabina",(0,.08,.54),(1.72,1.82,.66),"olive",pivot,.18)
    rod("Escotilla",(0,.2,.85),(0,.2,.96),.49,"steel",pivot)
    elev=joint("Elevacion",(0,-.76,.56),0,(0,-17,0),pivot)
    for a,b,r,key in [(0,.57,.21,"olive"),(.57,2.45,.117,"slate"),(2.45,2.76,.17,"steel")]:
        rod("Tubo",(0,-a,0),(0,-b,0),r,key,elev)

def robot():
    box("Nucleo",(0,0,1.37),(.85,.6,.72),"paint",edge=.13)
    rod("Reactor",(0,-.31,1.4),(0,-.37,1.4),.19,"brass")
    rod("Luz",(0,-.37,1.4),(0,-.39,1.4),.118,"glow")
    head=joint("Cuello",(0,0,1.78),2,(-36,36,-36))
    box("Casco",(0,0,.22),(.74,.51,.47),"enamel",head,.11)
    box("Visor",(0,-.24,.22),(.58,.085,.23),"slate",head)
    for s in (-1,1):
        orb("Ojo",(s*.15,-.29,.22),(.06,.026,.076),"glow",head)
        x=s*.246
        box("Pie",(x,-.07,.13),(.37,.54,.26),"slate")
        rod("Piston",(x,0,.25),(x,0,1.09),.112,"steel")
        box("Tibia",(x,0,.48),(.32,.32,.42),"paint")
        orb("Rodilla",(x,0,.73),(.18,.17,.16),"brass")
        shoulder=joint("Hombro",(s*.54,0,1.59),0,(-12,34,-12))
        orb("Junta",(0,0,0),(.19,.19,.19),"brass",shoulder)
        rod("Brazo",(0,0,0),(s*.16,0,-.46),.118,"steel",shoulder)
        arm=joint("Codo",(s*.16,0,-.46),0,(0,-50,0),shoulder)
        box("Antebrazo",(0,-.23,0),(.26,.52,.26),"enamel",arm)
        for j in (-1,1):
            box("Pinza",(j*.09,-.58,0),(.064,.24,.14),"slate",arm)

def stretcher():
    box("Colchon",(0,0,.9),(.74,1.92,.155),"olive",edge=.065)
    box("Almohada",(0,.64,1.01),(.57,.46,.12),"enamel",edge=.05)
    for s in (-1,1):
        x=s*.39
        for z in (.79,1.06): rod("Baranda",(x,-1,z),(x,1,z),.033,"rust")
        for j in (-1,1):
            y=.82*j
            rod("Pata",(x,y,.12),(x,y,1.07),.037,"steel")
            rod("Rueda",(x-.04,y,.1),(x+.04,y,.1),.1,"rubber")
            rod("Diagonal",(x,y,.22),(x,-y,.81),.026,"rust")
            rod("Asa",(x,y,.84),(x,y,1.11),.043,"rust")
        rod("Soporte",(-.4,s*.82,.41),(.4,s*.82,.41),.033,"rust")

def tree():
    rod("Tronco",(0,0,0),(.12,0,3.8),.39,"soot",r2=.13)
    for i in range(12):
        a=i*2.4
        p=(1.3*cos(a),1.3*sin(a),2.72+i*.21)
        rod("Rama",(.08,0,1.32+i*.19),p,.12,"soot" if p[0]<0 else "wood",r2=.032)
        if p[0]>0: orb("Copa",p,(1.07,.9,.82),"leaf")
        else:
            for j in range(3):
                rod("Brasa",(p[0]+j*.12,p[1],p[2]),(p[0]+.1,p[1],p[2]+.3+.14*j),.11,"ember",r2=.009,n=7)

def facade(cathedral):
    w=6 if cathedral else 4
    h=6 if cathedral else 3
    box("Mamposteria",(0,2,h/2),(2*w,4,h),"stone")
    for z in (.24,h-.28,h):
        box("Cornisa",(0,1.95,z),(2*w+.36,4.48,.2),"enamel")
    for i in range(-2,3):
        x=i*w*.38
        r=w*.135
        high=2.55 if cathedral else 1.96
        box("Puerta",(x,-.08,high/2),(2*r,.18,high),"wood" if i==0 else "glass")
        rod("Arco",(x,-.18,high),(x,0,high),r,"wood" if i==0 else "glass",n=32)
        for j in range(13):
            a=pi*j/12
            box("Dovela",(x+(r+.11)*cos(a),-.22,high+(r+.11)*sin(a)),(.22,.28,(r+.11)*.26),"enamel",rot=(0,-a,0))
        for side in [-1,1]:
            px=x+side*(r+.113)
            rod("Pilar",(px,-.21,0),(px,-.21,high),.127,"enamel")
            box("Capitel",(px,-.2,high),(.35,.37,.17),"stone")
        if not cathedral:
            for k in range(4):
                box("Desgaste",(x-.43+k*.24,-.133,.36+(k+i)%3*.15),(.19,.08,.09),"rust")
    if cathedral:
        for s in [-1,1]:
            x=s*5.5
            box("Campanario",(x,.8,4.5),(2.55,2.6,9),"stone")
            for z in [4.2,6.3,8.97]:
                box("Cornisa",(x,.8,z),(2.92,2.97,.22),"enamel")
            for j in [-1,1]:
                box("Campana",(x+.51*j,-.52,7.6),(.61,.14,1.48),"slate")
                rod("Boveda",(x+.51*j,-.61,8.34),(x+.51*j,-.48,8.34),.304,"slate")
            orb("Cupula",(x,.8,9.12),(1.28,1.28,1.38),"enamel")
            rod("Aguja",(x,.8,10.4),(x,.8,11.34),.06,"brass")
            box("Cruz",(x,.8,10.98),(.57,.1,.09),"brass")
        for i in range(7):
            box("Fronton",(0,0,6+i*.21),(7.55-i*.94,.7,.23),"enamel")
        rod("Medallon",(0,-.43,5.28),(0,-.24,5.28),.65,"brass")
        for i in range(3):
            box("Atrio",(0,-1+i*.25,.09*i+.045),(8,1.22-i*.25,.09),"stone")
    else:
        for s in [-1,1]:
            box("Tejado",(0,2+s*1.12,3.46),(8.67,2.66,.14),"tile",rot=(-s*.32,0,0))
            for i in range(33):
                if s<0 and i in (5,6,14,22): continue
                x=-4.16+i*.26
                rod("Teja",(x,2,3.93),(x,2+s*2.43,3.13),.115,"tile",n=8)
        for i in range(8):
            box("Revoque",(-3.9+i*.09,-.06,.6+i*.215),(.12,.09,.28),"soot",rot=(0,.44,0))

def custom(spec):
    """Compile validated shapes to a small set of closed bpy operations."""
    parts=spec["parts"]
    if not isinstance(parts,list) or not 1<=len(parts)<=24: raise ValueError("Partes")
    instructions=[]
    for i,part in enumerate(parts):
        name=part["name"]
        shape=part["shape"]
        center,size,path=part["center"],part["size"],part["path"]
        key,j=part["finish"],part["joint"]
        if not isinstance(name,str) or not 1<=len(name)<=35 or key not in PALETTE or j not in ("fijo","giro","bisagra"): raise ValueError("Pieza")
        if not isinstance(path,list) or not 2<=len(path)<=14: raise ValueError("Perfil")
        for v in [center,size]+path:
            if not isinstance(v,list) or len(v)!=3 or not all(type(x) in (float,int) and isfinite(x) and abs(x)<=32 for x in v): raise ValueError("Medidas")
        if min(size)<.01: raise ValueError("Escala")
        pivot=None
        if j!="fijo":
            pivot=joint("Junta_%02d"%i,center,2 if j=="giro" else 0,(0,90 if j=="giro" else 40,0))
        origin=(0,0,0) if pivot else center
        if shape=="caja": obj=box(name,origin,size,key)
        elif shape=="elipsoide": obj=orb(name,origin,[v/2 for v in size],key)
        elif shape=="torno":
            if any(r<.002 or (k and h<=path[k-1][1]) for k,(r,h,_) in enumerate(path)): raise ValueError("Perfil de revolución")
            obj=lathe(name,origin,[(h,r) for r,h,_ in path],key,32)
        elif shape=="tubo":
            curve=bpy.data.curves.new(name,"CURVE")
            curve.dimensions="3D"
            curve.resolution_u=6
            curve.bevel_depth=size[0]*.5
            curve.bevel_resolution=2
            curve.use_fill_caps=True
            spline=curve.splines.new("BEZIER")
            spline.bezier_points.add(len(path)-1)
            for point,co in zip(spline.bezier_points,path):
                point.co=co
                point.handle_left_type=point.handle_right_type='AUTO'
            obj=bpy.data.objects.new(name,curve)
            bpy.context.collection.objects.link(obj)
            obj.location=origin
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active=obj
            bpy.ops.object.convert(target="MESH")
            finish(obj,name,key)
        else: raise ValueError("Forma desconocida")
        if pivot: obj.parent=pivot
        instructions.append(part)
    return instructions

def checked_glb(path):
    if not 20<path.stat().st_size<=128*1024**2: raise ValueError("Tamaño GLB")
    with path.open("rb") as f:
        magic,ver,total,n,typ=struct.unpack("<4sIII4s",f.read(20))
        if magic!=b"glTF" or ver!=2 or total!=path.stat().st_size or typ!=b"JSON" or n>16*1024**2: raise ValueError("Cabecera GLB")
        header=json.loads(f.read(n))
    if any("uri" in entry for k in ["buffers","images"] for entry in header.get(k,[])): raise ValueError("GLB con referencias externas")
    if not header.get("meshes"): raise ValueError("Sin mallas")
    return header

def meshes():
    return [o for o in bpy.context.scene.objects if o.type=="MESH"]

def bounds():
    bpy.context.view_layer.update()
    pts=[o.matrix_world@Vector(p) for o in meshes() for p in o.bound_box]
    if not pts or not all(isfinite(x) and abs(x)<500 for p in pts for x in p): raise ValueError("Geometría fuera de escala")
    lo=Vector(map(min,zip(*pts)))
    hi=Vector(map(max,zip(*pts)))
    if min(hi-lo)<.0001: raise ValueError("Objeto sin volumen")
    return lo,hi

def progress(root,n,label):
    tmp=root/"progress.tmp"
    tmp.write_text(json.dumps(dict(percent=n,label=label)),encoding="utf8")
    tmp.replace(root/"progress.json")

def export(target):
    bpy.ops.export_scene.gltf(filepath=str(target),export_format="GLB",export_yup=True,
        export_animations=True,export_animation_mode="SCENE",export_frame_range=True,
        export_cameras=False,export_lights=False,export_extras=False,export_apply=True)
    return checked_glb(target)

def stats(path):
    data=checked_glb(path)
    faces=sum(data["accessors"][p["indices"] if "indices" in p else p["attributes"]["POSITION"]]["count"]//3
        for m in data["meshes"] for p in m["primitives"])
    if not 0<faces<=1000000: raise ValueError("Presupuesto de caras")
    return dict(faces=faces,sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
        clips=[a.get("name","") for a in data.get("animations",[])],skins=len(data.get("skins",[])),
        materials=len(data.get("materials",[])),bytes=path.stat().st_size)

def render_views(root,quality,lo,hi):
    sc=bpy.context.scene
    sc.render.engine='CYCLES'
    sc.cycles.device='CPU'
    sc.cycles.samples=(1,3,6)[quality]
    sc.cycles.max_bounces=2
    sc.cycles.use_denoising=False
    sc.render.resolution_x=sc.render.resolution_y=(224,320,448)[quality]
    sc.render.resolution_percentage=100
    sc.render.image_settings.file_format="PNG"
    sc.render.film_transparent=True
    sc.world=bpy.data.worlds.new("Estudio")
    sc.world.color=(.4,.42,.46)
    center=(hi+lo)*.5
    radius=(hi-lo).length
    for i,vec in enumerate([(3,-4,6),(-4,2,3)]):
        bpy.ops.object.light_add(type='SUN',location=center+Vector(vec))
        lamp=bpy.context.object
        lamp.data.energy=[2.8,1.6][i]
        lamp.data.angle=.3
        lamp.rotation_euler=(-Vector(vec)).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add()
    cam=bpy.context.object
    sc.camera=cam
    cam.data.type='ORTHO'
    cam.data.clip_end=5000
    for i,(key,direction) in enumerate(VIEWS.items()):
        delta=Vector(direction).normalized()*radius*2
        cam.location=center+delta
        cam.rotation_euler=(-delta).to_track_quat('-Z','Y').to_euler()
        corners=[cam.rotation_euler.to_matrix().transposed()@(o.matrix_world@Vector(c)-center)
                 for o in meshes() for c in o.bound_box]
        cam.data.ortho_scale=2.21*max(max(abs(p.x),abs(p.y)) for p in corners)
        sc.render.filepath=str(root/(key+".png"))
        bpy.ops.render.render(write_still=True)
        progress(root,30+i*10,"Vista "+str(i+1)+" / 5")

def stylize(config):
    if config["style"]=="nocturno": PALETTE.update(paint="284267",enamel="83bbcb",brass="bdd7f1",stone="748694",olive="294761")
    if config["style"]=="cobre": PALETTE.update(paint="9b4326",enamel="efc78e",olive="7f4f3b",steel="b97d4d",stone="c28d66")
    if config.get("accent"):
        if not re.fullmatch("[0-9a-fA-F]{6}",config["accent"]): raise ValueError("Color")
        PALETTE.update(paint=config["accent"],olive=config["accent"],stone=config["accent"])

def build(root):
    mats.clear()
    job=json.loads((root/"job.json").read_text(encoding="utf8"))
    kind=job["kind"]
    q=int(job["quality"])
    if kind not in TYPES or q not in range(3): raise ValueError("Especificación")
    progress(root,3,"Preparando geometría")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stylize(job)
    source=kind in ("knight","zombie","photo")
    if source:
        checked_glb(root/"source.glb")
        bpy.ops.import_scene.gltf(filepath=str(root/"source.glb"))
        if kind=="zombie":
            for mat in bpy.data.materials:
                if not mat.use_nodes: continue
                bs=next((n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
                if not bs: continue
                socket=bs.inputs["Base Color"]
                if socket.links:
                    mix=mat.node_tree.nodes.new("ShaderNodeMixRGB")
                    mix.blend_type="MULTIPLY"
                    mix.inputs[0].default_value=1
                    mix.inputs[2].default_value=(.42,.85,.29,1)
                    mat.node_tree.links.new(socket.links[0].from_socket,mix.inputs[1])
                    mat.node_tree.links.new(mix.outputs[0],socket)
                else: socket.default_value=(.25,.55,.14,1)
    elif kind=="custom":
        custom(job["plan"])
    elif kind in ("wreck","recipe"):
        recipe=job.get("recipe") if kind=="recipe" else dict(kind="Clásico",floors=1,high=True,scale=1,bend=0,color="#342f2a")
        legacy.generate(recipe,root/"raw.glb")
        (root/"raw.glb").unlink()
        if kind=="wreck":
            for o in meshes():
                o.data.materials.clear()
                o.data.materials.append(material("rust" if o.name in ("Trim","Lamp","Chrome") else "soot"))
                if o.name in ("Paint","Glass"):
                    for vert in o.data.vertices:
                        x,y,z=vert.co
                        if z>.82: vert.co.z-=.24*(z-.82)*(1+sin(y*3+x))
        else:
            for o in meshes():
                m=o.modifiers.new("Bisel adaptativo","BEVEL")
                m.width=min(.025,min(o.dimensions)*.05)
                m.segments=2
                m.limit_method='ANGLE'
    else:
        {"king":king,"tank":tank,"robot":robot,"stretcher":stretcher,"tree":tree,
         "colonial":lambda:facade(False),"cathedral":lambda:facade(True)}[kind]()
    sc=bpy.context.scene
    moving=kind in ("robot","tank") or (kind=="custom" and any(p["joint"]!="fijo" for p in job["plan"]["parts"]))
    if moving: sc.frame_end=49
    sc.frame_set(1)
    if not source:
        for o in meshes():
            if o.data.validate(): print("Malla reparada",o.name)
    lo,hi=bounds()
    size=hi-lo
    progress(root,18,"Exportando geometría de escritorio")
    pc=root/"pc.glb"
    android=root/"android.glb"
    if kind in ("knight","zombie"):
        data=bytearray((root/"source.glb").read_bytes())
        if kind=="zombie":
            # Preserve the full skin and clip library without baking a single action.
            header=checked_glb(root/"source.glb")
            for mat in header.get("materials",[]):
                mat.setdefault("pbrMetallicRoughness",{})["baseColorFactor"]=[.42,.85,.29,1]
            raw=json.dumps(header,separators=(",",":")).encode()
            raw+=b" "*(-len(raw)%4)
            tail=data[20+struct.unpack_from("<I",data,12)[0]:]
            data=struct.pack("<4sIII4s",b"glTF",2,20+len(raw)+len(tail),len(raw),b"JSON")+raw+tail
        pc.write_bytes(data)
    else: export(pc)
    high=stats(pc)
    if moving and not high["clips"]: raise ValueError("Faltan articulaciones")
    if kind in ("knight","zombie") and not (high["clips"] and high["skins"]): raise ValueError("Falta el rig")
    render_views(root,q,lo,hi)
    bpy.ops.wm.save_as_mainfile(filepath=str(root/"original.blend"),compress=True,check_existing=False)
    progress(root,78,"Preparando variante móvil")
    if not high["skins"]:
        ratio=min((.39,.59,.78)[q],(4400,10500,20000)[q]/high["faces"])
        for o in meshes():
            if len(o.data.polygons)<8: continue
            mod=o.modifiers.new("LOD móvil","DECIMATE")
            mod.ratio=max(.035,ratio)
            mod.use_collapse_triangulate=True
        export(android)
        if stats(android)["faces"]>high["faces"]: shutil.copyfile(pc,android)
    else: shutil.copyfile(pc,android)
    low=stats(android)
    if high["clips"]!=low["clips"]: raise ValueError("Animaciones distintas entre variantes")
    for path in (pc,android):
        progress(root,87 if path==pc else 94,"Reimportando "+path.name)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(path))
        bounds()
        if moving:
            name="Torreta" if kind=="tank" else "Cuello" if kind=="robot" else next(o.name for o in bpy.data.objects if o.name.startswith("Junta_"))
            node=bpy.data.objects[name]
            bpy.context.scene.frame_set(1)
            first=node.matrix_world.copy()
            bpy.context.scene.frame_set(25)
            if first==node.matrix_world: raise ValueError("Articulación inmóvil")
    record=dict(pc=high,android=low,meters=[size.x,size.z,size.y],views=list(VIEWS),
                center=[(lo.x+hi.x)/2,(lo.z+hi.z)/2,-(lo.y+hi.y)/2],source=kind,blender=bpy.app.version_string)
    for name in ("noel_assets.py","noel_model.py"):
        if (HERE/name).resolve()!=(root/name).resolve(): shutil.copyfile(HERE/name,root/name)
    (root/"report.json").write_text(json.dumps(record,indent=2),encoding="utf8")
    progress(root,100,"Verificado en Blender")

if __name__=="__main__":
    root=Path(sys.argv[sys.argv.index("--")+1]).resolve()
    try:
        build(root)
    except Exception as exc:
        (root/"failure.txt").write_text(str(exc)[:512],encoding="utf8")
        raise
