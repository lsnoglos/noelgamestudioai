"""Check downloaded alpha artifacts and compare the Android game with its source NLS."""
from hashlib import file_digest, sha256
import json
from pathlib import Path
import sys
from zipfile import ZipFile

LEGACY = {"NoelGameStudioAI-Win64.zip", "NoelAdventure-Android.apk", "NoelAdventure.nls", "Bosque.nls"}


RACING = {"NoelGameStudioAI-Win64.zip", "NoelRacing-Android.apk", "NoelRacing.nls"}


def check(ok, label):
    if not ok:
        raise ValueError(label)


def project(path, mode):
    with ZipFile(path) as z:
        check(z.testzip() is None, path.name)
        manifest = json.loads(z.read("manifest.json"))
        payload = z.read("project.json")
        data = json.loads(payload)
        check(manifest["format"] == 1 and manifest["mode"] == data["mode"] == mode, "NLS version or mode")
        check(manifest["id"] == data["id"], "NLS identity")
        check(sha256(payload).hexdigest() == manifest["project_sha256"], "NLS document")
        for name, entry in manifest["inventory"].items():
            blob = z.read("resources/" + name)
            check(len(blob) == entry["bytes"] and sha256(blob).hexdigest() == entry["sha256"], name)
        print(path.name, len(data["levels"]), "areas,", len(data["assets"]), "library entries")
        return data


def verify(folder):
    sums = (folder / "SHA256SUMS.txt").read_text().splitlines()
    hashes = {name: digest for digest, name in (line.split() for line in sums)}
    racing = "NoelRacing.nls" in hashes
    products = RACING if racing else LEGACY
    updates = {"NoelStudio-Update.json", "NoelStudio-core.zip", "NoelStudio-tools.zip"}
    if updates & hashes.keys():
        products = products | updates
    check(set(hashes) == products and len(sums) == len(products), "Unexpected product list")
    for name in sorted(products):
        with (folder / name).open("rb") as f:
            check(file_digest(f, "sha256").hexdigest() == hashes[name], name)
    with ZipFile(folder / "NoelGameStudioAI-Win64.zip") as z:
        check(z.testzip() is None, "Windows ZIP")
        for name in ("NoelGameStudioAI.exe", "NoelGameStudioAI.pck", "tools/Godot.exe"):
            check(z.getinfo("NoelGameStudioAI/" + name).file_size > 0, name)
    title = "NoelRacing" if racing else "NoelAdventure"
    if not racing:
        project(folder / "Bosque.nls", "3D")
    data = project(folder / (title + ".nls"), "3D" if racing else "2D")
    with ZipFile(folder / (title + "-Android.apk")) as apk:
        forbidden = ["assets/editor/", "assets/ai/", ".gguf", ".keystore", "llama-server", "triposr"]
        check(not any(word in name.lower() for name in apk.namelist() for word in forbidden), "Private APK files")
        check(apk.testzip() is None, "Android ZIP")
        for arch in ("arm64-v8a", "x86_64"):
            check(apk.getinfo(f"lib/{arch}/libgodot_android.so").file_size > 0, arch)
        game = json.loads(apk.read("assets/game.noel"))
        fields = set("audio difficulties format genre goal graphics keys levels menu mode name progression rules sounds tempo touch volume".split())
        if racing:
            fields = (fields - {"progression", "sounds"}) | {"racing"}
            if "lan" in data:
                fields.add("lan")
                check(data["lan"] == {"mode":"LAN","players":4,"discovery":True,"version":1}, "LAN policy")
            check([x["course"]["biome"] for x in game["levels"]] == ["Ciudad", "Campo", "Costa", "Volcanes"], "Circuit order")
            check(game["graphics"]["height"] > game["graphics"]["width"], "Portrait display")
        if racing and data["graphics"].get("profile"):
            ids = {item["key"] for item in game["levels"][0]["capsules"]}
            check({"city", "rain", "wet", "reflections", "traffic", "garage", "ambience"} <= ids, "City dependencies")
            services = {"boost", "energy", "shop", "stops", "walkers", "dust", "sequence"}
            for area in game["levels"]:
                active = {item["key"]:item["value"] for item in area["capsules"]}
                check(services <= active.keys(), "Journey capsules in "+area["name"])
                check((active["boost"], active["energy"], active["walkers"], active["shop"]) == (18, 90, 300, 1), "Default tuning")
            check(game["racing"]["save_id"] == "0e88e098e0c4d3a4", "Alpha 6 save namespace")
            check("water" in {item["key"] for item in game["levels"][2]["capsules"]}, "Coast")
            check(all("assets/assets/"+key+"_hdr.png.bytes" in apk.namelist() for key in ("sky", "dusk")), "Environment")
            check(not any("blender" in k.lower() or k.endswith(".py") for k in apk.namelist()), "Editor dependencies")
            with ZipFile(folder / "NoelGameStudioAI-Win64.zip") as bundle:
                for item in ("noel_model.py", "noel_assets.py", "BLENDER-COPYING.txt"):
                    check(bundle.getinfo("NoelGameStudioAI/tools/" + item).file_size > 0, item)
        check(set(game) == fields | {"assets"}, "APK fields")
        for key in fields:
            check(game[key] == data[key], key)
        used = {obj["asset"] for area in data["levels"] for obj in area["objects"]}
        if racing:
            config = data["racing"]
            used.update(config["traffic"] + [config["dog"], config["obstacle"]])
        check(set(game["assets"]) == used, "Referenced assets")
        for key, asset in game["assets"].items():
            src = data["assets"][key]
            media = apk.read("assets/resources/" + asset["file"] + ".bytes")
            check(sha256(media).hexdigest() == src["sha256"], key)
            for field in set(src) - {"file", "local", "tags", "sha256", "source", "url", "original", "date", "animations"}:
                check(asset[field] == src[field], f"{key}.{field}")
        print(title, "matches the APK,", len(used), "assets verified")


if __name__ == "__main__":
    verify(Path(sys.argv[1]))
