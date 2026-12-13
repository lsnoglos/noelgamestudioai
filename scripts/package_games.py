"""Package verified game builds without staging directories or debug credentials."""
from pathlib import Path
import sys
import zipfile
import shutil
import hashlib
import json

def package(base, out):
    out.mkdir(exist_ok=True,parents=True)
    for platform in ("Windows","Web"):
        choices=list(base.glob(platform+"-*"))
        if len(choices)!=1: raise ValueError(f"Require a single {platform} output")
        bundle=out/f"Bosque-abandonado-{platform}.zip"
        with zipfile.ZipFile(bundle,"w",zipfile.ZIP_DEFLATED,compresslevel=6) as z:
            for file in sorted(choices[0].iterdir()):
                if file.suffix.lower() in {".txt",".exe",".html",".js",".wasm",".pck",".png"}:
                    z.write(file,file.name)
            for n in ["godot-copyright.txt","godot-license.txt","hero_LICENSE.txt","skeleton_LICENSE.txt"]:
                z.write(Path(__file__).resolve().parents[1]/"third_party"/n,"licenses/"+n)
        with zipfile.ZipFile(bundle) as z:
            if z.testzip(): raise ValueError("Error ZIP")
    choices=list(base.glob("Android-*/*.apk"))
    if len(choices)!=1: raise ValueError("Require a single APK")
    apk=out/"Bosque-abandonado-Android.apk"
    shutil.copyfile(choices[0],apk)
    with zipfile.ZipFile(apk) as z:
        assert not z.testzip()
        names=z.namelist()
        for forbidden in ["assets/editor/","assets/ai/","assets/laboratory_3d/",".gguf",".keystore",".ckpt"]:
            assert not any(forbidden in name for name in names)
        d=json.loads(z.read("assets/game.noel"))
        assert not {"memory","history"}.intersection(d)
        assert {o["asset"] for a in d["levels"] for o in a["objects"]}==set(d["assets"])
        assert all("assets/assets/"+a["file"]+".bytes" in names for a in d["assets"].values())
        print("APK verified",len(d["levels"]),len(d["assets"]),[len(a["objects"]) for a in d["levels"]])
    for p in sorted(out.glob("Bosque*")):
        with p.open("rb") as f: print(p.name,p.stat().st_size,hashlib.file_digest(f,"sha256").hexdigest())

if __name__=="__main__": package(Path(sys.argv[1]),Path(sys.argv[2]))
