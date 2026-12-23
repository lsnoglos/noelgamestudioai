"""Build the ten pilot cases using the installed Blender, one CPU job at a time."""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
import shutil
import tempfile

ROOT=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser()
parser.add_argument("destination",type=Path)
parser.add_argument("--blender",default="blender")
parser.add_argument("--cases",nargs="+",default="king robot stretcher tree wreck colonial cathedral knight zombie tank".split())
args=parser.parse_args()
base=args.destination.resolve()
base.mkdir(exist_ok=True,parents=True)
kit=json.loads((ROOT/"assets/kit.json").read_text(encoding="utf8"))
for kind in args.cases:
    if kind not in "king robot stretcher tree wreck colonial cathedral knight zombie tank".split(): raise ValueError(kind)
    folder=Path(tempfile.mkdtemp(prefix=kind+"-",dir=base))
    job=dict(kind=kind,style="natural",quality=0)
    job.update(author="Noel Asset Studio",license="CC0-1.0")
    if kind in ("knight","zombie"):
        data=kit["knight" if kind=="knight" else "barbarian"]
        source=ROOT/"assets"/data["file"]
        assert hashlib.sha256(source.read_bytes()).hexdigest()==data["sha256"]
        shutil.copyfile(source,folder/"source.glb")
        job.update({k:data[k] for k in ("license","author","source")})
    (folder/"job.json").write_text(json.dumps(job),encoding="utf8")
    print("Generating",kind,flush=True)
    with open(folder/"run.log","wb") as log:
        subprocess.run([args.blender,"-b","--factory-startup","-t","4","--disable-autoexec","--python-exit-code","1","--python",str(ROOT/"scripts/noel_assets.py"),"--",str(folder)],stdout=log,stderr=subprocess.STDOUT,timeout=360,check=True)
    report=json.loads((folder/"report.json").read_text(encoding="utf8"))
    assert report["android"]["faces"]<=report["pc"]["faces"]
    assert all((folder/(view+".png")).stat().st_size>200 for view in report["views"])
    print(kind,report["pc"]["faces"],report["android"]["faces"],len(report["pc"]["clips"]),flush=True)
