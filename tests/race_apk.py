"""Verify both results of the editor's export service, including the edited variant."""
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import zipfile

root, tools = map(Path,sys.argv[1:3])
for name, source, model, speed, x in [
    ("NoelRacing-Android","NoelRacing","classic",126,-16),
    ("RacingEdited","RacingEdited","coupe",159,-19)
]:
    path=root/(name+'.apk')
    subprocess.run([tools/"apksigner","verify","--verbose",path],check=True)
    info=subprocess.check_output([tools/"aapt","dump","badging",path],text=True)
    assert 'android.permission.VIBRATE' in info
    permissions=subprocess.check_output([tools/"aapt","dump","permissions",path],text=True)
    for permission in ('android.permission.INTERNET','android.permission.ACCESS_NETWORK_STATE'):
        assert permission in permissions, permission
    print('Verified Android LAN permissions',name)
    assert 'org.noel.racing' in info and 'arm64-v8a' in info and 'x86_64' in info
    with zipfile.ZipFile(root/(source+'.nls')) as archive:
        project=json.loads(archive.read('project.json'))
    with zipfile.ZipFile(path) as archive:
        files=archive.namelist()
        assert not any(x in f.lower() for f in files for x in ['assets/editor/','assets/ai/','.gguf','.keystore','llama-server','triposr'])
        doc=json.loads(archive.read('assets/game.noel'))
        assert doc['mode']=='3D' and 'racing' in doc and not {'history','memory','author'}.intersection(doc)
        assert project.get('lan') == {'mode':'LAN','players':4,'discovery':True,'version':1}, 'LAN sample policy'
        for k in ('levels','racing','graphics','menu','touch','keys','rules','volume','lan'):
            assert doc[k]==project[k],k
        for entry in doc['assets'].values():
            assert hashlib.sha256(archive.read('assets/resources/'+entry['file']+'.bytes')).hexdigest()==entry['file'].split('.')[0]
        area=doc['levels'][0]
        player=next(x for x in area['objects'] if x['role']=='jugador')
        assert (player['asset'],player['components']['top'],area['objects'][1]['x'])==(model,speed,x)
        print("Verified APK, both ABIs, NLS, assets and editor changes",name,model,speed,x)
