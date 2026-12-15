"""Build cumulative, hash-verified update groups from the same portable directory."""
import hashlib
import json
import os
from pathlib import Path
import re
import zipfile


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def write_updates(dest, out, tag):
    if not re.fullmatch(r"v0\.2\.0-alpha\.[0-9]+", tag):
        raise ValueError("Invalid alpha tag")
    version = {"tag": tag, "schema": 1}
    (dest / "version.json").write_text(json.dumps(version), encoding="utf-8")
    groups = {"core": [], "tools": []}
    for p in sorted(dest.rglob("*")):
        if not p.is_file() or p.name == "version.json":
            continue
        rel = p.relative_to(dest).as_posix()
        group = "tools" if rel.startswith(("tools/llama/", "tools/templates/")) or rel.endswith(".exe") else "core"
        groups[group].append(p)
    manifest = {"schema": 1, "tag": tag, "groups": []}
    for group, paths in groups.items():
        name = "NoelStudio-" + group + ".zip"
        package = out / name
        files = []
        with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as z:
            for p in paths:
                rel = p.relative_to(dest).as_posix()
                z.write(p, rel)
                files.append({"path": rel, "bytes": p.stat().st_size, "sha256": digest(p)})
        manifest["groups"].append({"name": group, "asset": name, "bytes": package.stat().st_size,
                                   "sha256": digest(package), "files": files})
    (out / "NoelStudio-Update.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")


def verify(out):
    manifest = json.loads((out / "NoelStudio-Update.json").read_text())
    with zipfile.ZipFile(out / "NoelGameStudioAI-Win64.zip") as full:
        expected = {n.removeprefix("NoelGameStudioAI/") for n in full.namelist()} - {"version.json"}
        actual = set()
        for group in manifest["groups"]:
            package = out / group["asset"]
            assert digest(package) == group["sha256"] and package.stat().st_size == group["bytes"]
            with zipfile.ZipFile(package) as z:
                assert set(z.namelist()) == {f["path"] for f in group["files"]}
                for f in group["files"]:
                    name = f["path"]
                    assert name not in actual
                    actual.add(name)
                    data = z.read(name)
                    assert len(data) == f["bytes"] and hashlib.sha256(data).hexdigest() == f["sha256"]
                    assert full.read("NoelGameStudioAI/" + name) == data
        assert actual == expected
        assert json.loads(full.read("NoelGameStudioAI/version.json"))["tag"] == manifest["tag"]
    print("PASS Update groups match the complete Windows portable")


if __name__ == "__main__":
    import sys
    verify(Path(sys.argv[1]))
