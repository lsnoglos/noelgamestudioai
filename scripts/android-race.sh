#!/usr/bin/env bash
# Use the same disposable API 33 emulator, after the landscape regression.
set -euo pipefail
apk="$1"
work="$2"
trap 'adb logcat -d | grep -E "Noel |godot|FATAL EXCEPTION|AndroidRuntime" | tail -60 || true' ERR
adb shell settings put system user_rotation 0
adb shell wm size 720x1280
adb install "$apk"
adb logcat -c
adb shell monkey -p org.noel.racing -c android.intent.category.LAUNCHER 1
wait_for_log() {
    for _ in {1..55}; do
        sleep 2
        adb logcat -d >"$work/racing.log"
        if grep -E 'SCRIPT ERROR|Program linking failed|FATAL EXCEPTION' "$work/racing.log"; then return 1; fi
        if grep -F "$1" "$work/racing.log"; then return 0; fi
    done
    return 1
}
wait_for_log 'Noel runtime | Noel Racing'
sleep 5
adb exec-out screencap -p > "$work/portrait.png"
python3 - "$work/portrait.png" <<'PY'
from pathlib import Path
import struct, sys
w,h=struct.unpack('>II',Path(sys.argv[1]).read_bytes()[16:24])
print("Android display",w,h)
assert h>w
PY
# Open the actual exported LAN lobby and bind an ENet host on API 33.
adb shell input tap 360 621
wait_for_log "Noel LAN | buscar"
adb shell input tap 360 361
wait_for_log "Noel LAN | sala"
adb exec-out screencap -p > "$work/lan-room.png"
adb shell input tap 360 1165
sleep 2
# Continuar starts a first run when no profile exists.
adb shell input tap 201 920
wait_for_log "Noel play | Ciudad | Carreras"
adb shell input swipe 80 1160 80 1160 700
wait_for_log 'Noel racing | dirección'
# Same portrait layout as the editor's driving controls. The log is emitted on use.
adb shell input tap 580 1026
wait_for_log 'Noel racing | turbo'
adb shell pidof org.noel.racing
adb exec-out screencap -p > "$work/playing.png"
if [[ -n "${RUNNER_TEMP:-}" ]]; then
    mkdir -p "$RUNNER_TEMP/race-check"
    cp "$work/portrait.png" "$work/playing.png" "$work/lan-room.png" "$RUNNER_TEMP/race-check/"
    grep 'Noel ' "$work/racing.log" > "$RUNNER_TEMP/race-check/launch.txt"
fi
