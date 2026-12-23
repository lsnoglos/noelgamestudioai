#!/usr/bin/env bash
# For an ephemeral GitHub-hosted Linux runner with Android SDK licenses provisioned.
set -euo pipefail
sandbox=$(mktemp -d)
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
export ANDROID_AVD_HOME="$sandbox/devices"
mkdir -p "$ANDROID_AVD_HOME"
image='system-images;android-33;google_apis;x86_64'
sdkmanager 'build-tools;36.0.0' 'emulator' 'platform-tools' "$image" </dev/null
avdmanager create avd --name NoelTest --package "$image" --device pixel_4 <<<no
# Limit access to the current ephemeral runner account, if KVM is available.
if [[ -c /dev/kvm && ! -w /dev/kvm ]]; then
    sudo setfacl -m "u:$(id -un):rw" /dev/kvm
fi
emulator -avd NoelTest -no-audio -no-window -no-boot-anim -no-snapshot -gpu lavapipe -no-metrics >"$sandbox/emulator.log" 2>&1 &
emu=$!
trap 'kill "$emu" 2>/dev/null || true' EXIT
if [[ -z "${1:-}" ]]; then
    base=https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable
    curl --fail --location --retry 2 --silent --show-error "${base}_linux.x86_64.zip" -o "$sandbox/godot.zip"
    echo "9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65  $sandbox/godot.zip" | sha512sum -c
    unzip -q "$sandbox/godot.zip" -d "$sandbox"
    curl --fail --location --retry 2 --silent --show-error "${base}_export_templates.tpz" -o "$sandbox/engine.tpz"
    echo "ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079  $sandbox/engine.tpz" | sha512sum -c
    templates="$HOME/.local/share/godot/export_templates/4.7.2.stable"
    mkdir -p "$templates"
    unzip -qj "$sandbox/engine.tpz" templates/android_debug.apk templates/version.txt -d "$templates"
    "$sandbox/Godot_v4.7.2-stable_linux.x86_64" --headless --script scripts/projects.gd -- "$sandbox"
    "$sandbox/Godot_v4.7.2-stable_linux.x86_64" --headless --script scripts/export.gd -- Android "$sandbox" "$sandbox/Bosque.nls"
    apk=("$sandbox"/Android-*/*.apk)
    godot="$sandbox/Godot_v4.7.2-stable_linux.x86_64"
    mkdir -p "$sandbox/race"
    "$godot" --headless --script scripts/export.gd -- Android "$sandbox/race" "$sandbox/NoelRacing.nls"
    race=("$sandbox"/race/Android-*/*.apk)
    package=org.noel.bosque
    expected="Noel runtime | Bosque abandonado | 469"
    play="Noel play | El vado | Normal"
else
    apk=("$1")
    godot="${GODOT_BIN:-godot}"
    race=("${2:-}")
    package=org.noel.adventure
    expected="Noel runtime | Noel Adventure |"
    play="Noel play | Bosque de la aventura | Normal"
fi
for _ in {1..120}; do
    if ! kill -0 "$emu"; then tail -50 "$sandbox/emulator.log"; exit 1; fi
    if [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then break; fi
    sleep 3
done
adb install "${apk[0]}"
# Set the dedicated test AVD to landscape before launching Godot, avoiding a surface resize during startup.
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1
adb shell wm size 720x1280
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
sleep 3
adb logcat -c
adb shell monkey -p "$package" -c android.intent.category.LAUNCHER 1
for _ in {1..40}; do
    adb logcat -d >"$sandbox/device.log"
    if grep -F "$expected" "$sandbox/device.log"; then
        sleep 4
        adb shell pidof "$package"
        grep -E 'OpenGL API|Vulkan API' "$sandbox/device.log" || true
        for frame in {1..6}; do
            adb exec-out screencap -p > "$sandbox/menu.png"
            if "$godot" --headless --script tests/menu_hit.gd -- "$sandbox/menu.png" "$sandbox/hit"; then break; fi
            sleep 3
        done
        if [[ ! -s "$sandbox/hit" ]]; then
            adb shell dumpsys window | grep -E 'mCurrentFocus|mFocusedApp' || true
            break
        fi
        read -r button_x button_y < "$sandbox/hit"
        adb shell input tap "$button_x" "$button_y"
        for t in {1..20}; do
            sleep 2
            adb logcat -d >"$sandbox/device.log"
            if grep -F "$play" "$sandbox/device.log"; then
                adb shell input swipe 205 530 355 530 1350
                sleep 2
                adb logcat -d >"$sandbox/device.log"
                if [[ "$package" == org.noel.adventure ]]; then
                    grep -F 'Noel input | touch move' "$sandbox/device.log"
                    adb shell input tap 972 604
                    sleep 2
                    adb logcat -d >"$sandbox/device.log"
                    grep -F 'Noel input | jump' "$sandbox/device.log"
                fi
                if grep -E 'SCRIPT ERROR|Program linking failed|FATAL EXCEPTION' "$sandbox/device.log"; then exit 1; fi
                adb shell pidof "$package"
                if [[ -n "${race[0]}" ]]; then
                    adb shell am force-stop "$package"
                    bash scripts/android-race.sh "${race[0]}" "$sandbox"
                fi
                if [[ -n "${1:-}" && -f "$(dirname "$1")/AjedrezLR-Android.apk" ]]; then
                    adb install -r "$(dirname "$1")/AjedrezLR-Android.apk"
                    adb logcat -c
                    adb shell monkey -p org.noel.ajedrez 1
                    sleep 8
                    adb shell pidof org.noel.ajedrez
                    adb logcat -d > "$sandbox/chess.log"
                    grep -F "Ajedrez LR listo" "$sandbox/chess.log"
                    if grep -E 'SCRIPT ERROR|FATAL EXCEPTION' "$sandbox/chess.log"; then exit 1; fi
                fi
                if [[ -n "${1:-}" && -f "$(dirname "$1")/LeonLuz-Android.apk" ]]; then
                    adb install -r "$(dirname "$1")/LeonLuz-Android.apk"
                    adb logcat -c
                    luz=org.noel.luz8d3f09bc7f8e4dfa
                    adb shell monkey -p "$luz" 1
                    for _ in {1..40}; do
                        adb logcat -d > "$sandbox/luz.log"
                        if grep -F 'Ceniza y luz | 2.5D' "$sandbox/luz.log"; then break; fi
                        sleep 2
                    done
                    sleep 3
                    adb shell input tap 600 430
                    sleep 2
                    adb shell input swipe 205 648 205 648 900
                    adb shell input tap 1190 646
                    sleep 2
                    adb shell pidof "$luz"
                    adb logcat -d > "$sandbox/luz.log"
                    for action in partida avanzar disparar; do grep -F "Tableau | $action" "$sandbox/luz.log"; done
                    if grep -E 'SCRIPT ERROR|FATAL EXCEPTION' "$sandbox/luz.log"; then exit 1; fi
                    adb exec-out screencap -p > "$RUNNER_TEMP/race-check/LeonLuz.png"
                fi
                exit 0
            fi
        done
        break
    fi
    sleep 2
done
tail -40 "$sandbox/emulator.log"
grep -E "godot|AndroidRuntime|FATAL|$package" "$sandbox/device.log" | tail -60
exit 1
