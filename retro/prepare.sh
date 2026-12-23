#!/usr/bin/env bash
set -euo pipefail
out="$1"
mkdir -p "$out" "$out/classes" "$out/dex"
tools="$ANDROID_HOME/build-tools/35.0.0"
jar="$ANDROID_HOME/platforms/android-35/android.jar"
if [[ ! -f "$jar" || ! -x "$tools/d8" ]]; then
    "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" 'build-tools;35.0.0' 'platforms;android-35' </dev/null
fi
javac --release 8 -cp "$jar" -d "$out/classes" retro/Player.java
"$tools/d8" --min-api 26 --lib "$jar" --output "$out/dex" "$out"/classes/org/noel/retro/*.class
"$tools/aapt2" link --manifest retro/AndroidManifest.xml -I "$jar" -o "$out/base.apk"
unzip -p "$out/base.apk" AndroidManifest.xml > "$out/AndroidManifest.xml"
cp "$out/dex/classes.dex" "$out/classes.dex"
curl -fsSL --retry 3 https://github.com/EmulatorJS/EmulatorJS/releases/download/v4.2.3/4.2.3.7z -o "$out/data.7z"
echo "07d451bc06fa3ad04ab30d9b94eb63ac34ad0babee52d60357b002bde8f3850b  $out/data.7z" | sha256sum -c
7z x -y -o"$out/runtime" "$out/data.7z" >/dev/null
find "$out/runtime" -type f | grep -E 'loader.js|fceumm|parallel_n64|snes9x|compression/|emulator.min' | head -60
python3 - "$out" <<'PY'
import sys, pathlib
p=pathlib.Path(sys.argv[1])/'AndroidManifest.xml'
for word in ["NoelRetroGame00000000000","org.noel.retro.r0000000000000000"]:
 print(word, p.read_bytes().count(word.encode('utf-16le')))
PY
