"""Compare the portable campaign and standalone Android release."""
import json
import sys
from pathlib import Path
from zipfile import ZipFile

dist = Path(sys.argv[1])
with ZipFile(dist / "LeonLuz.nls") as nls, ZipFile(dist / "LeonLuz-Android.apk") as apk:
    source = json.loads(nls.read("project.json"))
    game = json.loads(apk.read("assets/game.noel"))
    assert len(game["levels"]) == 7 and source["levels"] == game["levels"]
    assert game["id"] == source["id"] and game["tableau"] == 1
    for path in Path("assets").glob("retablo*.webp"):
        assert apk.read("assets/" + path.as_posix() + ".bytes") == path.read_bytes()
    for abi in ["arm64-v8a", "x86_64"]:
        assert "lib/" + abi + "/libgodot_android.so" in apk.namelist()
    print("PASS León · campañas y arte coincidentes")
