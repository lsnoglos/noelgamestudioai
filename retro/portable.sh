#!/usr/bin/env bash
set -euo pipefail
cache="$RUNNER_TEMP/kit"
out="$GITHUB_WORKSPACE/dist"
mkdir -p "$cache" "$out"
package=Godot_v4.7.2-stable_linux.x86_64
if ! test -f "$cache/$package.zip"; then
    curl -fsSL --retry 3 "https://github.com/godotengine/godot/releases/download/4.7.2-stable/$package.zip" -o "$cache/$package.zip"
fi
echo "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65  $cache/$package.zip" | sha512sum -c
unzip -oq "$cache/$package.zip" -d "$cache"
echo "ziglang==0.14.1 --hash=sha256:6eb9d4d759b292c83810dbee2e9e8e3fbfbf01d864e6e9811bae711fd74e1c2f" >"$cache/probe.lock"
python3 -m pip install --target "$cache/zigpkg" --require-hashes --only-binary=:all: -r "$cache/probe.lock"
"$cache/zigpkg/ziglang/zig" c++ -target x86_64-windows-gnu -O2 -s -fno-exceptions -fno-rtti engine/hardware.cpp -ldxgi -o "$cache/hardware.exe"
godot="$cache/$package"
python3 scripts/portable.py "$cache" "$out" --godot "$godot" --probe "$cache/hardware.exe" --retro "$cache"
"$godot" --headless --main-pack "$out/NoelGameStudioAI/NoelGameStudioAI.pck" --quit-after 6 |& tee "$cache/pack.log"
if grep -E 'ERROR:|^FAIL' "$cache/pack.log"; then exit 1; fi
for test in studio2 canvas chess_project tableau acceptance; do
    timeout 150 "$godot" --headless --fixed-fps 60 --script "tests/$test.gd" |& tee "$cache/$test.log"
    if grep -E 'ERROR:|^FAIL' "$cache/$test.log"; then exit 1; fi
done
