#!/usr/bin/env bash
set -euo pipefail
kit="$RUNNER_TEMP/kit"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$kit/avd"
mkdir -p "$ANDROID_AVD_HOME"
image='system-images;android-33;google_apis;x86_64'
sdkmanager emulator platform-tools "$image" </dev/null
avdmanager create avd --name RetroTest --package "$image" --device pixel_4 <<<no
if [[ -c /dev/kvm && ! -w /dev/kvm ]]; then sudo setfacl -m "u:$(id -un):rw" /dev/kvm; fi
emulator -avd RetroTest -no-audio -no-window -no-boot-anim -no-snapshot -gpu lavapipe -no-metrics >"$kit/emu.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
for _ in {1..100}; do
  kill -0 "$pid" || { tail "$kit/emu.log"; exit 1; }
  [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]] && break
  sleep 3
done
adb shell wm dismiss-keyguard
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell wm size 720x1280
for i in 0 1 2; do
  file="$(cat "$kit/out/$i.txt")"
  rom=fixture.nes
  if [[ "$i" == 1 ]]; then rom=fixture.sfc; fi
  if [[ "$i" == 2 ]]; then rom=fixture.z64; fi
  hash=$(sha256sum "$kit/out/$rom" | cut -c1-16)
  app="org.noel.retro.r$hash"
  adb install "$file"
  adb logcat -c
  adb shell am start -W -n "$app/org.noel.retro.Player"
  for _ in {1..34}; do
    sleep 2
    adb logcat -d >"$kit/logcat"
    if grep -E 'NoelRetro started|FATAL EXCEPTION' "$kit/logcat"; then break; fi
  done
  grep -Ei 'NoelRetro|FATAL EXCEPTION|chromium.*error|net::err' "$kit/logcat" |cut -c1-240|tail -26 || true
  if [[ "$i" == 2 ]]; then sleep 20; else sleep 4; fi
  adb exec-out screencap -p > "$kit/$i.png"
  grep -F 'NoelRetro started' "$kit/logcat"
  adb shell am force-stop "$app"
done
