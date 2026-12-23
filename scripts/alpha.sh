#!/usr/bin/env bash
# Reproducible prerequisites on an Ubuntu x86_64 developer host with Android SDK.
# Exercise route capsules, LAN, the updater, and the request-specific model catalog contract on the release SHA.
set -euo pipefail
: "${ANDROID_HOME:?Android SDK required}" "${JAVA_HOME:?JDK required}"
cache=$(realpath -m "$1")
out=$(realpath -m "$2")
mkdir -p "$cache" "$out"
package=Godot_v4.7.2-stable_linux.x86_64
if ! test -f "$cache/$package.zip"; then
    curl -fsSL --retry 3 "https://github.com/godotengine/godot/releases/download/4.7.2-stable/$package.zip" -o "$cache/$package.zip"
fi
echo "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65  $cache/$package.zip" | sha512sum -c
unzip -oq "$cache/$package.zip" -d "$cache"
godot="$cache/$package"
# Fail before packaging if the required release integration cannot generate a real GLB.
if [ -n "${NOEL_BLENDER:-}" ] || [ "${GITHUB_ACTIONS:-}" = true ]; then
    test -x "${NOEL_BLENDER:-/usr/bin/blender}"
    timeout 120 "$godot" --headless --script tests/procedural_models.gd -- --generate 2>&1 | tee "$cache/procedural_blender.log"
    if grep -E 'ERROR:|^FAIL ' "$cache/procedural_blender.log"; then exit 1; fi
elif [ -x /usr/bin/blender ]; then
    timeout 120 "$godot" --headless --script tests/procedural_models.gd -- --generate 2>&1 | tee "$cache/procedural_blender.log"
    if grep -E 'ERROR:|^FAIL ' "$cache/procedural_blender.log"; then exit 1; fi
fi
echo "ziglang==0.14.1 --hash=sha256:6eb9d4d759b292c83810dbee2e9e8e3fbfbf01d864e6e9811bae711fd74e1c2f" >"$cache/probe.lock"
python3 -m pip install --target "$cache/zigpkg" --require-hashes --only-binary=:all: -r "$cache/probe.lock"
"$cache/zigpkg/ziglang/zig" c++ -target x86_64-windows-gnu -O2 -s -fno-exceptions -fno-rtti engine/hardware.cpp -ldxgi -o "$cache/hardware.exe"
python3 scripts/portable.py "$cache" "$out" --godot "$godot" --probe "$cache/hardware.exe"
templates="$HOME/.local/share/godot/export_templates/4.7.2.stable"
mkdir -p "$templates"
unzip -qoj "$cache/Godot_v4.7.2-stable_export_templates.tpz" templates/android_debug.apk templates/version.txt -d "$templates"
# leon exercises a full walk through all seven stages with continuous fire.
# chess_mobile checks the projected touch grid for both LAN seats and camera reset.
export NOEL_RECIPES="$cache/recipes.json"
for test in tableau leon chess_rules chess_mobile chess_preview chess_project studio2 route2 gltf acceptance inspect route canvas progression menus drive journey route_ops stop_scene race_scene race_plan endurance capsules graphics models avenue wizard composition worlds lan_field lan_room lan_export editor_visual combat3d updater procedural_models; do
    timeout 150 "$godot" --headless --fixed-fps 60 --script "tests/$test.gd" 2>&1 | tee "$cache/$test.log"
    if grep -E 'ERROR:|^FAIL ' "$cache/$test.log"; then exit 1; fi
done

# Arena uses real elapsed time and two isolated ENet peers and physics worlds.
timeout 150 "$godot" --headless --script tests/combat_lan.gd 2>&1 | tee "$cache/combat_lan.log"
if grep -E 'ERROR:|^FAIL ' "$cache/combat_lan.log"; then exit 1; fi
# The two-peer check uses real elapsed time and separate ENet processes.
python3 -u tests/lan_pair.py "$godot" | tee "$cache/lan_pair.log"
"$godot" --headless --script scripts/projects.gd -- "$out"
"$godot" --headless --script tests/deliver.gd -- "$out" Android reexport
python3 tests/apk.py "$out" "$ANDROID_HOME/build-tools/36.0.0"
"$godot" --headless --script tests/race_delivery.gd -- "$out" Android
python3 tests/race_apk.py "$out" "$ANDROID_HOME/build-tools/36.0.0"
export NOEL_CHESS_TEMPLATE="$out/NoelGameStudioAI/tools/templates/android_chess.apk"
"$godot" --headless --script tests/chess_delivery.gd -- "$out" Android
python3 scripts/chess_template.py "$out/AjedrezLR-Android.apk"
(cd "$out" && sha256sum NoelGameStudioAI-Win64.zip NoelRacing.nls NoelRacing-Android.apk NoelStudio-Update.json NoelStudio-core.zip NoelStudio-tools.zip > SHA256SUMS.txt)
python3 tests/verify_release.py "$out"

python3 scripts/update_bundle.py "$out"
"$godot" --headless --script tests/tableau_delivery.gd -- "$out" Android
unzip -tq "$out/LeonLuz-Android.apk"
python3 tests/tableau_apk.py "$out"

"$godot" --headless --script tests/leon.gd -- "$out"
test -s "$out/LeonCeniza.apk"
"${NOEL_BLENDER:-/usr/bin/blender}" -b --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/leon_kit.py -- "$cache/recipes.json" "$out/CenizaGLB"
