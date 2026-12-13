"""Build the isolated TripoSR worker from a pinned, verified source tree."""
import hashlib
import shutil
import sys
import urllib.request
import zipfile
from pathlib import Path

REV = "107cefdc244c39106fa830359024f6a2f1c78871"
BASE = "https://huggingface.co/stabilityai/TripoSR/resolve/5b521936b01fbe1890f6f9baed0254ab6351c04a/"
FILES = {
    "tripo.zip": ("https://codeload.github.com/VAST-AI-Research/TripoSR/zip/"+REV,
                  "a7b3871a1b4377bef96cbfb99bdc952bdd4f5df9f65fea4208d978a343fd1162"),
    "weights/config.json": ("https://huggingface.co/facebook/dino-vitb16/resolve/main/config.json",
                            "b87c0270b97db085fd82cf114a761fd0f62ae7914fbd407c752a2260646b689c"),
    "weights/config.yaml": (BASE+"config.yaml","74ca708ce086bf68e97709ea6b3d91f14717921c04691e84043f0eb8fcc68e62"),
    "weights/model.ckpt": (BASE+"model.ckpt","429e2c6b22a0923967459de24d67f05962b235f79cde6b032aa7ed2ffcd970ee"),
}


def verify(path, sha):
    with path.open("rb") as f:
        if hashlib.file_digest(f, "sha256").hexdigest() != sha:
            raise ValueError(f"No se pudo verificar {path.name}")


def prepare(root):
    for name,(url,sha) in FILES.items():
        p=root/name
        p.parent.mkdir(exist_ok=True, parents=True)
        if not p.exists():
            tmp=p.with_suffix(".part")
            with urllib.request.urlopen(url,timeout=180) as response, tmp.open("wb") as dst:
                print(f"Fetching {name}", flush=True)
                shutil.copyfileobj(response,dst,4*1024*1024)
            verify(tmp,sha)
            tmp.replace(p)
        verify(p,sha)
    with zipfile.ZipFile(root/"tripo.zip") as archive:
        prefix=f"TripoSR-{REV}/"
        for entry in archive.namelist():
            if not entry.startswith(prefix+"tsr/") or not entry.endswith(".py"):
                continue
            p=root/entry[len(prefix):]
            p.parent.mkdir(exist_ok=True,parents=True)
            src=archive.read(entry).decode()
            # Offline DINO config. No optional background network or native CUDA extension.
            src=src.replace("import rembg\n","").replace("image = rembg.remove(image, session=rembg_session, **rembg_kwargs)",'raise ValueError("Use a cutout with alpha")')
            src=src.replace("from torchmcubes import marching_cubes","from noel_worker import marching_cubes")
            src=src.replace("from huggingface_hub import hf_hub_download","from noel_worker import local_config as hf_hub_download")
            src=src.replace('torch.load(weight_path, map_location="cpu")','torch.load(weight_path, map_location="cpu", weights_only=True)')
            p.write_text(src,encoding="utf-8")
        (root/"TripoSR-LICENSE.txt").write_bytes(archive.read(prefix+"LICENSE"))
    shutil.copyfile(Path(__file__).with_name("noel_worker.py"),root/"noel_worker.py")


if __name__=="__main__":
    prepare(Path(sys.argv[1]).resolve())
