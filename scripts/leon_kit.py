# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the same bounded recipes offered by the editor."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from noel_model import generate

source, output = map(Path, sys.argv[sys.argv.index("--") + 1:])
output.mkdir(parents=True, exist_ok=True)
recipes = json.loads(source.read_text(encoding="utf8"))
assert len(recipes) == 18
for i, recipe in enumerate(recipes):
    name = recipe["label"]
    assert all(c.isalnum() or c == " " for c in name)
    dest = output / f"{i:02d}-{name}.glb"
    generate(recipe, str(dest))
    assert dest.read_bytes()[:4] == b"glTF"
(output / "CC0.txt").write_text("Noel Game Studio AI · CC0-1.0 · https://creativecommons.org/publicdomain/zero/1.0/\n", encoding="utf8")
(output / "recipes.json").write_bytes(source.read_bytes())
