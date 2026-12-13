"""One job per process. Use only the preinstalled verified local model."""
import os
import sys
import traceback
from pathlib import Path

ROOT=Path(__file__).resolve().parent
os.environ["HF_HUB_OFFLINE"]="1"


def local_config(repo_id, filename):
    if (repo_id,filename)!=("facebook/dino-vitb16","config.json"):
        raise ValueError("Configuración sin verificar")
    return str(ROOT/"weights/config.json")


def marching_cubes(level,iso):
    from skimage.measure import marching_cubes as extract
    import torch
    xyz,faces,_,_=extract(level.detach().cpu().numpy(),iso)
    return torch.from_numpy(xyz[:,::-1].copy()),torch.from_numpy(faces.copy()).long()


def reconstruct(source,target,res):
    import torch
    import numpy as np
    from PIL import Image, ImageOps
    from tsr.system import TSR
    torch.set_num_threads(min(6,os.cpu_count() or 1))
    device="cuda:0" if torch.cuda.is_available() else "cpu"
    with Image.open(source) as image:
        image=ImageOps.exif_transpose(image).convert("RGBA")
        image=image.crop(image.getbbox())
        image.thumbnail((440,440),Image.Resampling.LANCZOS)
        canvas=Image.new("RGB",(512,512),(128,128,128))
        canvas.paste(image,((512-image.width)//2,(512-image.height)//2),image)
    model=TSR.from_pretrained(str(ROOT/"weights"),"config.yaml","model.ckpt").eval().to(device)
    model.renderer.set_chunk_size(8192)
    with torch.inference_mode():
        scene=model([canvas],device=device)
        mesh=model.extract_mesh(scene,True,resolution=min(max(res,48),256))[0]
    if not len(mesh.faces) or not np.isfinite(mesh.vertices).all():
        raise ValueError("No se obtuvo una superficie válida")
    mesh.fix_normals()
    mesh.apply_transform([[1,0,0,0],[0,0,1,0],[0,-1,0,0],[0,0,0,1]])
    mesh.apply_translation(-np.array([mesh.centroid[0],mesh.bounds[0,1],mesh.centroid[2]]))
    target.with_suffix(".tmp").write_bytes(mesh.export(file_type="glb"))
    target.with_suffix(".tmp").replace(target)
    print(device,len(mesh.vertices),len(mesh.faces),target.name)


if __name__=="__main__":
    target=Path(sys.argv[2])
    try:
        reconstruct(sys.argv[1],target,int(sys.argv[3]))
    except Exception:
        target.with_suffix(".error").write_text(traceback.format_exc(),encoding="utf-8")
        raise
