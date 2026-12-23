#!/usr/bin/env bash
set -euo pipefail
kit="$RUNNER_TEMP/kit"
cd "$kit"
package=Godot_v4.7.2-stable_linux.x86_64
curl -fsSL --retry 3 "https://github.com/godotengine/godot/releases/download/4.7.2-stable/$package.zip" -o godot.zip
echo "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65  godot.zip" | sha512sum -c
unzip -q godot.zip
cd "$GITHUB_WORKSPACE"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
if ! test -f "$ANDROID_HOME/build-tools/36.0.0/lib/apksigner.jar"; then sdkmanager 'build-tools;36.0.0' </dev/null; fi
godot="$kit/$package"
echo "GODOT=$godot" >>"$GITHUB_ENV"
cp "$RUNNER_TEMP/diagnostic/Noel.z64" "$kit/blue.z64"
timeout 90 "$godot" --headless --script tests/retro.gd -- "$kit/out" "$kit" "$kit/runtime/data" Android "$kit/blue.z64" |& tee "$kit/log"
if grep -E 'ERROR:|^FAIL ' "$kit/log"; then exit 1; fi
for i in 0 1 2; do
  file="$(cat "$kit/out/$i.txt")"
  unzip -tq "$file"
  "$ANDROID_HOME/build-tools/36.0.0/aapt" dump badging "$file" | head -3 || true
done
