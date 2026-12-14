"""Runtime dependency worker launched by the editor's verified uv executable."""
from pathlib import Path
import subprocess
import urllib.request
import shutil
import zipfile
import sys
import hashlib
import tempfile
import traceback

TOOLS = Path(__file__).resolve().parent
BLENDER = ("https://download.blender.org/release/Blender4.5/blender-4.5.13-windows-x64.zip",
           "b5fdf800ce65fa2f209e8f68d02667e4d720fa1c42f247c72d1882ab04decba6")
UV = TOOLS / "uv.exe"
JDK = ("https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_windows_hotspot_17.0.21.1_2.zip",
       "eafba0944f777abdc74d5aad16049c9b5a1275b6ce99e2939ba9f7f3e6f08c87")
PLATFORM = ("https://dl.google.com/android/repository/platform-tools_r37.0.4-win.zip",
            "03970b47fa3fa4115287c1ed1a47226bbee4d7af467abf42b31ddcdbac02722a")
BUILD = ("https://dl.google.com/android/repository/build-tools_r36_windows.zip",
         "aa1095cb14d83e483818a748a2c06faaeb8e601561b06a356a119a1b2ca280d3")


def install_zip(spec, dest, marker):
    if (dest/marker).is_file():
        return
    with tempfile.TemporaryDirectory(dir=TOOLS) as tmp:
        path=Path(tmp)/"package.zip"
        with urllib.request.urlopen(spec[0],timeout=180) as src,path.open("wb") as out:
            shutil.copyfileobj(src,out)
        with path.open("rb") as f:
            if hashlib.file_digest(f,"sha256").hexdigest()!=spec[1]:
                raise ValueError("Firma de integridad no válida")
        with zipfile.ZipFile(path) as z:
            z.extractall(Path(tmp)/"verified")
        source=next((Path(tmp)/"verified").iterdir())
        if not (source/marker).is_file():
            raise FileNotFoundError(marker)
        dest.parent.mkdir(parents=True,exist_ok=True)
        shutil.copytree(source,dest,dirs_exist_ok=True)


def lab(log):
    dest=TOOLS/"lab"
    venv=dest/"venv"
    if not (venv/"Scripts/python.exe").exists():
        subprocess.run([UV,"venv","--python",sys.executable,venv],check=True,stdout=log,stderr=log)
    subprocess.run([UV,"pip","sync","--require-hashes","--python",venv/"Scripts/python.exe",
                    TOOLS/"windows.lock"],check=True,stdout=log,stderr=log)
    subprocess.run([sys.executable,TOOLS/"prepare.py",dest],check=True,stdout=log,stderr=log)


if __name__=="__main__":
    with (TOOLS/"install.log").open("w",encoding="utf-8") as log:
        try:
            if sys.argv[1]=="Android":
                install_zip(JDK,TOOLS/"java","bin/keytool.exe")
                install_zip(PLATFORM,TOOLS/"android/platform-tools","adb.exe")
                install_zip(BUILD,TOOLS/"android/build-tools/36.0.0","lib/apksigner.jar")
            elif sys.argv[1]=="Blender":
                install_zip(BLENDER,TOOLS/"blender","blender.exe")
            elif sys.argv[1]=="TripoSR":
                lab(log)
            else:
                raise ValueError("Componente no admitido")
            print("OK",file=log)
        except Exception:
            traceback.print_exc(file=log)
            raise SystemExit(1)
