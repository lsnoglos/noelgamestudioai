"""Prepare the visual catalogue using Kenney New Platformer Pack 1.1 (CC0) and Noel art."""
import hashlib, json, sys, zipfile
from pathlib import Path
import xml.etree.ElementTree as ET
folder=Path(__file__).resolve().parents[1]/'assets'
archive=Path(sys.argv[1])
if hashlib.sha256(archive.read_bytes()).hexdigest()!='553b907f3f0e505ab65f56f245ccaff3123c8fe3f3a0dfce9373b996bfc18cc2':
    raise ValueError('Unexpected pack')
sources={}
with zipfile.ZipFile(archive) as z:
    for k in ('backgrounds','characters','enemies','tiles'):
        stem=f'Spritesheets/spritesheet-{k}-default'
        name=k+'.png'
        (folder/name).write_bytes(z.read(stem+'.png'))
        for r in ET.fromstring(z.read(stem+'.xml')):
            sources[r.get('name')]=(name,[int(r.get(m)) for m in ('x','y','width','height')])
for i in range(4):
    sources['guardian'+str(i)]=('guardian.png',[i*256,0,256,256])
assets={}
def add(key,title,role,w,h,l,frames,tags=''):
    parts=[sources[k] for k in frames.split()]
    file=parts[0][0]
    assets[key]=dict(label=title,role=role,file=file,sha256=hashlib.sha256((folder/file).read_bytes()).hexdigest(),
        author='Noel Game Studio AI' if file=='guardian.png' else 'Kenney',license='CC0-1.0',w=w,h=h,layer=l,
        frames=[p[1] for p in parts],fps=7,tags=tags+' '+frames)
for color,label in [('yellow','Luz'),('green','Menta'),('purple','Malva'),('pink','Coral'),('beige','Nube')]:
    add(color,label,'jugador',88,88,9,' '.join('character_'+color+'_'+s for s in ('idle','walk_a','walk_b','jump','hit','duck','climb_a','climb_b')),'hero player')
    assets[color]['clips']={'reposo':[0],'correr':[1,2],'salto':[3],'daño':[4],'agacharse':[5],'trepar':[6,7]}
for key,title,role,frames in [('slime','Gelatina','patrulla','slime_normal_walk_a slime_normal_walk_b'),('frog','Rana','saltador','frog_idle frog_jump'),('bat','Mosca','volador','fly_a fly_b'),('bee','Abeja','perseguidor','bee_a bee_b'),('snail','Caracol','patrulla','snail_walk_a snail_walk_b'),('sentinel','Vigía','tirador','barnacle_attack_a barnacle_attack_b'),('fire','Ascua','patrulla','slime_fire_walk_a slime_fire_walk_b'),('bird','Mariquita','adorno','ladybug_fly ladybug_rest')]:
    add(key,title,role,64,64,8 if role!='adorno' else 3,frames,'enemigo enemy')
add('boss','Rey del eclipse','jefe',186,186,8,'guardian0 guardian1 guardian2 guardian3','boss monstruo')
assets['boss']['clips']={'reposo':[0,1],'ataque':[2,1],'derrota':[2,3]}
for k,t,r,f in [('coin','Moneda','moneda','coin_gold coin_gold_side coin_gold'),('heart','Corazón','salud','heart'),('life','Vida extra','vida','hud_player_yellow'),('shield','Escudo','escudo','gem_blue'),('boots','Aceleración','velocidad','gem_green'),('wings','Vuelo','vuelo','gem_yellow'),('double','Doble salto','doble','gem_red'),('magic','Pulso solar','pulso','star'),('key','Llave','llave','key_yellow'),('spikes','Espinas','trampa','spikes'),('saw','Sierra','trampa','saw_a saw_b'),('lava','Lava','trampa','lava_top lava_top_low'),('chest','Bloque premio','bloque','block_coin'),('spring','Resorte','rebote','spring spring_out'),('exit','Meta','salida','sign_exit'),('door','Puerta','puerta','door_closed'),('flag','Bandera','bandera','flag_green_a flag_green_b')]:
    sz=64 if r in ('bloque','trampa','salida','bandera','rebote','puerta') else 52
    add(k,t,r,sz,sz,7,f)
for k,t,f in [('grass','Césped','terrain_grass_block_top'),('dirt','Tierra','terrain_grass_block_center'),('stone','Roca','terrain_stone_block_top'),('bricks','Muralla','bricks_grey'),('ice','Nieve','terrain_snow_block_top'),('sand','Arena','terrain_sand_block_top'),('wood','Madera','block_planks'),('platform','Plataforma','terrain_grass_horizontal_middle'),('bridge','Puente','bridge'),('moving','Móvil','block_plank')]:
    add(k,t,'móvil' if k=='moving' else 'suelo',64,64,6 if k in ('platform','moving','bridge') else 5,f)
for k,t,sz,l,f in [('sky','Cielo',720,0,'background_clouds'),('hills','Montañas',650,1,'background_fade_hills'),('trees','Bosque',490,4,'background_color_trees'),('cave','Colinas',650,1,'background_fade_mushrooms'),('bush','Arbusto',96,4,'bush'),('rock','Piedra',80,4,'rock'),('torch','Antorcha',64,4,'torch_on_a torch_on_b'),('arch','Arco',64,4,'door_closed_top'),('window','Ventana',64,4,'window'),('chain','Cadena',64,4,'chain'),('wall','Castillo',64,3,'bricks_grey'),('cloud','Nube',96,2,'terrain_grass_cloud'),('flower','Seta',60,4,'mushroom_red'),('leaves','Hierba',54,4,'grass')]:
    add(k,t,'adorno',sz,sz,l,f)
digest=hashlib.sha256((folder/'horizon.png').read_bytes()).hexdigest()
for key,x,y,w,h in [('sky',0,0,720,720),('hills',730,0,660,660),('trees',0,726,504,504),('cloud',530,730,142,85),('bird',530,840,76,65)]:
    entry=assets[key]
    entry.update(sha256=digest,file='horizon.png',author='Noel Game Studio AI',frames=[[x,y,w,h]])
    if key=='bird': entry.update(label='Ave',tags='ave pájaro bird',fps=4,frames=[[x,y,w,h],[x+90,y,w,h]])
(folder/'catalog2.json').write_text(json.dumps(assets,ensure_ascii=False,indent=1)+'\n',encoding='utf8')
