"""Inspect the products of tests/deliver.gd. Signature verification is also required."""
import hashlib
import json
import pathlib
import subprocess
import sys
import zipfile

out=pathlib.Path(sys.argv[1])
tool=pathlib.Path(sys.argv[2])
games=[]
for file in ("NoelAdventure-Android.apk","Edited.apk"):
    path=out/file
    subprocess.run([tool/"apksigner","verify","--verbose",path],check=True)
    report=subprocess.check_output([tool/"aapt","dump","badging",path],text=True)
    assert "org.noel.adventure" in report and "arm64-v8a" in report
    with zipfile.ZipFile(path) as archive:
        names=archive.namelist()
        assert "lib/arm64-v8a/libgodot_android.so" in names and "lib/x86_64/libgodot_android.so" in names
        assert not any(part in name.lower() for part in ('assets/editor/','assets/ai/','assets/examples/','.gguf','.keystore','llama-server','triposr') for name in names)
        doc=json.loads(archive.read("assets/game.noel"))
        assert doc["mode"]=="2D" and not {"memory","history","author"}.intersection(doc)
        for entry in doc["assets"].values():
            media=archive.read("assets/resources/"+entry["file"]+".bytes")
            assert hashlib.sha256(media).hexdigest()==entry["file"].split(".")[0]
        games.append(doc)
        print(path.name,len(names),'entries,',len(doc["assets"]),'used assets')
old,new=games
a,b=[doc['levels'][0]['objects'] for doc in games]
assert len(a)+1==len(b) and b[-1]['asset']=='bat'
assert [next(o['x'] for o in objects if o['asset']=='coin') for objects in [a,b]]==[310,275]
assert [g['difficulties'][1]['lives'] for g in games]==[3,5]
assert [g['sounds']['premio'] for g in games]==['premio','cura']
print("APK: movement, extra enemy, 3 -> 5 lives and new pickup sound verified")
