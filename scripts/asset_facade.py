# SPDX-License-Identifier: GPL-3.0-or-later
"""Standalone reference study. Run from Blender with -- <empty output folder>.
Facade based on architectural features visible in Adam Jones' public photograph.
No pixels of the photograph are mapped onto the model.
"""
from pathlib import Path
from math import pi, sin, cos
import math
import json
import sys
import bpy

sys.path.insert(0,str(Path(__file__).resolve().parent))
import noel_assets as studio
from noel_assets import box, rod, orb, lathe

def arch(x,y,z,r,top,material="wood",trim=True):
    box("Vano",(x,y,(z+top)/2),(2*r,.18,top-z),material,edge=0)
    rod("Medio punto",(x,y-.1,top),(x,y+.1,top),r,material,n=24)
    if trim:
        for i in range(15):
            a=pi*(i+.5)/15
            box("Dovela",(x+(r+.075)*cos(a),y-.09,top+(r+.075)*sin(a)),(.15,.18,(r+.076)*.215),"enamel",edge=.008,rot=(0,-a,0))
        for s in [-1,1]:
            box("Jamba",(x+s*(r+.07),y-.1,(top+z)/2),(.14,.16,top-z),"enamel",edge=.01)

def pier(x,y,z,height,r):
    rod("Fuste",(x,y,z+.26),(x,y,z+height-.26),r,"enamel",r2=r*.86,n=12)
    for a in [.21,height-.21]:
        box("Basa",(x,y,z+a),(r*2.65,r*2.65,.42),"stone")
        box("Collar",(x,y,z+a+.2),(r*3,r*3,.09),"enamel")

def tier(x,y,z,w,d):
    for i,(delta,out) in enumerate([(0,.03),(.125,.14),(.25,.26)]):
        box("Cornisa",(x,y,z+delta),(w+out,d+out,.11),"stone" if i==1 else "enamel",edge=.013)

def study(_):
    studio.PALETTE.update(stone="ded5bd",enamel="f8f2dc",wood="51382c",glass="283446",steel="857869")
    box("Cuerpo",(0,6.9,3.8),(22,13.8,7.6),"stone")
    box("Nave",(0,7,8.83),(12.8,13.7,2.48),"stone")
    for z in [.2,6.0,7.27]: tier(0,6.88,z,22.3,14.2)
    for i in [-1,0,1]:
        x=i*4.24
        top=3.68 if i==0 else 3.2
        r=1.21 if i==0 else 1.04
        arch(x,-.28,0,r,top)
        for sign in [-1,1]:
            box("Hoja",(x+sign*r*.5,-.4,1.67),(r*.91,.08,3.25),"wood",edge=.01)
            for h in [.62,1.68,2.71]:
                box("Panel",(x+sign*r*.5,-.45,h),(r*.68,.07,.76),"soot",edge=.017)
        box("Dintel",(x,-.34,top+r+.38),(2*r+.56,.38,.18),"enamel")
        arch(x,-.19,7.78,.48,8.65,"glass")
        for k in [-1,1]:
            pier(x+k*1.68,-.32,0,6,.245)
            pier(x+k*1.57,-.2,7.44,2.6,.18)
    for s in [-1,1]:
        x=s*8.86
        box("Torre",(x,1.24,5.31),(4.38,4.54,10.62),"stone")
        for z in [.21,3.83,6.01,7.38,10.45]: tier(x,1.24,z,4.47,4.66)
        for dx in [-1.75,1.75]:
            pier(x+dx,-1.15,0,6,.24)
            pier(x+dx,-1.15,6.31,4.06,.18)
        arch(x,-1.12,1.4,.54,2.84,"glass")
        arch(x,-1.12,4.44,.39,5.2,"glass",False)
        rod("Reloj",(x,-1.34,8.99),(x,-1.08,8.99),.79,"enamel",n=32)
        for k in range(12):
            a=pi*k/6
            box("Marca",(x+.63*sin(a),-1.36,8.99+.63*cos(a)),(.045,.03,.123),"steel",edge=0,rot=(0,a,0))
        box("Minutero",(x,-1.39,9.24),(.07,.056,.6),"slate")
        box("Horario",(x-.18,-1.39,8.99),(.41,.058,.07),"slate")
        box("Cámara",(x,1.24,12.02),(3.52,3.69,2.89),"stone")
        arch(x,-.66,10.83,.73,12.27,"slate")
        for k in [-1,1]: pier(x+k*1.4,-.65,10.78,2.52,.18)
        tier(x,1.24,13.35,3.83,4.03)
        rod("Tambor",(x,1.24,13.69),(x,1.24,14.28),1.52,"stone",n=12)
        orb("Cúpula",(x,1.24,14.24),(1.53,1.53,1.31),"enamel")
        for k in [-1,1]:
            rod("Pináculo",(x+k*1.59,-.43,13.5),(x+k*1.59,-.43,14.46),.18,"enamel",r2=.04)
        rod("Remate",(x,1.24,15.48),(x,1.24,16.21),.24,"stone",r2=.16)
        rod("Cruz",(x,1.24,16.21),(x,1.24,17.42),.046,"steel")
        box("Cruz",(x,1.24,17.06),(.74,.075,.08),"steel")
    tier(0,6.86,10.08,13.1,14.59)
    for i in range(25):
        t=i/24
        box("Frontón",(0,.04,10.4+t*2.24),(10.5-6*math.sqrt(t),.97,.12),"enamel",edge=.012)
    rod("Óculo",(0,-.54,11.37),(0,-.44,11.37),.65,"brass",n=32)
    for i in range(-4,5):
        x=i*1.07
        orb("Balaustre",(x,-.15,10.62),(.14,.14,.27),"enamel")
    for i in range(5):
        box("Grada",(0,-1.54,-.76+.17*i),(22.7-i*.12,3.83-i*.72,.17),"stone")
    # Keep the contact plane at ground level.
    for o in studio.meshes(): o.location.z+=.845

if __name__=="__main__":
    out=Path(sys.argv[sys.argv.index("--")+1]).resolve()
    out.mkdir(parents=True,exist_ok=True)
    if any(out.iterdir()): raise ValueError("Usa un directorio vacío")
    (out/"job.json").write_text(json.dumps(dict(kind="cathedral",quality=2,style="natural",study="Leon west front")),encoding="utf8")
    studio.facade=study
    studio.build(out)
