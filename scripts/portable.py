"""Build a portable Windows x64 editor from verified release binaries.

Usage: python scripts/portable.py CACHE OUT [--godot /path] [--probe /path]
"""
import argparse
import os
from update_bundle import write_updates
import hashlib
import shutil
import subprocess
import urllib.request
import zipfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
GODOT="https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_"
WIN="Godot_v4.7.2-stable_win64.exe.zip"
TPL="Godot_v4.7.2-stable_export_templates.tpz"
LLAMA="llama-b13171-bin-win-vulkan-x64.zip"
import chess_template
INPUTS={
    "sf18.tar":(chess_template.URL,chess_template.SHA),
    WIN:(GODOT+"win64.exe.zip","83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993"),
    TPL:(GODOT+"export_templates.tpz","ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079"),
    LLAMA:("https://github.com/ggml-org/llama.cpp/releases/download/b13171/"+LLAMA,"71436f810fce3195ce5f90603184cc14da31f5401c60d1624ef8c723ff74a0cd"),
    "uv.zip":("https://github.com/astral-sh/uv/releases/download/0.13.15/uv-x86_64-pc-windows-msvc.zip","acd56d3aa1f34368c52f7f5d3230abdf3e17f43247c396c0096821f5219b5c6c"),
}


def download(cache):
    cache.mkdir(parents=True,exist_ok=True)
    for name,(url,want) in INPUTS.items():
        path=cache/name
        if not path.exists():
            partial=cache/(name+".part")
            with urllib.request.urlopen(url,timeout=180) as src,partial.open("wb") as out:
                shutil.copyfileobj(src,out)
            partial.replace(path)
        with path.open("rb") as f:
            if hashlib.file_digest(f,"sha512" if len(want)==128 else "sha256").hexdigest()!=want:
                raise ValueError(f"No se pudo verificar {name}")


def copy(z,name,dest):
    dest.parent.mkdir(parents=True,exist_ok=True)
    with z.open(name) as src,dest.open("wb") as out:
        shutil.copyfileobj(src,out)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("cache",type=Path)
    parser.add_argument("out",type=Path)
    parser.add_argument("--godot",default="godot")
    parser.add_argument("--probe",type=Path)
    parser.add_argument("--retro",type=Path)
    args=parser.parse_args()
    version=subprocess.check_output([args.godot,"--version"],text=True).strip()
    if not version.startswith("4.7.2.stable"): raise ValueError(version)
    cache=args.cache.resolve()
    download(cache)
    out=args.out.resolve()
    dest=out/"NoelGameStudioAI"
    if dest.exists(): raise FileExistsError("Elige una carpeta de salida nueva")
    tools=dest/"tools"
    tools.mkdir(parents=True)
    subprocess.run([args.godot,"--headless","--script","scripts/pack.gd","--",dest/"NoelGameStudioAI.pck"],cwd=ROOT,check=True)
    (tools/"_sc_").touch()
    with zipfile.ZipFile(cache/WIN) as z:
        copy(z,"Godot_v4.7.2-stable_win64.exe",tools/"Godot.exe")
    with zipfile.ZipFile(cache/TPL) as z:
        for file in ["windows_release_x86_64.exe","android_debug.apk","web_nothreads_release.zip"]:
            copy(z,"templates/"+file,tools/"templates"/file)
        shutil.copyfile(tools/"templates/windows_release_x86_64.exe",dest/"NoelGameStudioAI.exe")
    chess_template.prepare(tools/"templates", cache/"sf18.tar")
    with zipfile.ZipFile(cache/LLAMA) as z:
        for name in z.namelist():
            if name=="llama-server.exe" or name.startswith("LICENSE") or (name.endswith(".dll") and ("-impl" not in name or name=="llama-server-impl.dll")):
                copy(z,name,tools/"llama"/Path(name).name)
    with zipfile.ZipFile(cache/"uv.zip") as z: copy(z,"uv.exe",tools/"uv.exe")
    if args.retro:
        for name in ("Player.exe", "Microsoft.Web.WebView2.Core.dll", "Microsoft.Web.WebView2.WinForms.dll",
                     "WebView2Loader.dll", "WebView2-LICENSE.txt", "AndroidManifest.xml", "classes.dex"):
            (tools/"retro").mkdir(exist_ok=True)
            shutil.copyfile(args.retro/name,tools/"retro"/name)
        shutil.copyfile(ROOT/"retro/install.ps1",tools/"retro/install.ps1")
        shutil.copyfile(ROOT/"docs/RETRO.md",dest/"RETRO.md")
    if args.probe: shutil.copyfile(args.probe,tools/"hardware.exe")
    for script in ["scripts/install.py","scripts/noel_model.py","scripts/noel_assets.py","scripts/BLENDER-COPYING.txt","laboratory_3d/prepare.py","laboratory_3d/noel_worker.py","laboratory_3d/windows.lock"]:
        shutil.copy(ROOT/script,tools)
    shutil.copytree(ROOT/"third_party",dest/"licenses")
    shutil.copy(ROOT/"THIRD_PARTY_NOTICES.md",dest)
    if (ROOT/"docs/INICIO.md").exists(): shutil.copy(ROOT/"docs/INICIO.md",dest)
    shutil.copy(ROOT/"scripts/NoelUpdate.ps1",dest)
    tag="v0.2.0-alpha."+os.environ.get("GITHUB_RUN_NUMBER","0")
    write_updates(dest,out,tag)
    with zipfile.ZipFile(out/"NoelGameStudioAI-Win64.zip","w",zipfile.ZIP_DEFLATED,compresslevel=5) as z:
        for p in sorted(dest.rglob("*")):
            if p.is_file(): z.write(p,p.relative_to(out))
    print(out/"NoelGameStudioAI-Win64.zip")
    print("Update assets:",tag)


if __name__=="__main__": main()
