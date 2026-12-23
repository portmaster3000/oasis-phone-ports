#!/bin/bash
# push-launcher.sh <name>   Installs the app's newest build (only from the home screen) and copies its launcher files into the app's own
# folder on the phone: mockups\<name>-frames\frame_*.jpg, any other *.png there as frame_<file>.png (cut-outs: logo.png, rollL.png),
# and <name>-launcher-sounds\*.wav if there are any. The launcher folder is made BY THE APP (run-as): made by adb's shell the page
# got no pictures (2026-12-22). Nothing of the game goes into the APK.
export MSYS_NO_PATHCONV=1; A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; G=$1
M="C:/Users/dusti/Documents/minecraft mods code by ai/projects/ps2-android/mockups/$G-frames"
F=$(timeout 15 "$A" shell "dumpsys window | grep mCurrentFocus"); echo "$F" | grep -q "sec.android.app.launcher" || { echo "phone busy: $F"; exit 3; }
timeout 180 "$A" install -r D:/oasis-$G-android/app/build/outputs/apk/debug/app-debug.apk | tail -1
P=/sdcard/Android/data/com.oasis.$G/files
timeout 20 "$A" shell "mkdir -p $P; run-as com.oasis.$G mkdir $P/launcher 2>/dev/null; ls -lad $P/launcher | cut -c1-30"
for f in "$M"/frame_*.jpg; do timeout 60 "$A" push "$f" $P/launcher/ >/dev/null 2>&1; done
for f in "$M"/*.png; do b=$(basename "$f"); case "$b" in *check*|*-4x3*|*sheet*) continue;; esac; timeout 60 "$A" push "$f" $P/launcher/frame_$b >/dev/null 2>&1; done
for f in D:/oasis-tools/android/$G-launcher-sounds/*.wav; do [ -f "$f" ] && timeout 90 "$A" push "$f" $P/launcher/ >/dev/null 2>&1; done
# the animated boot (boot-rec.sh + boot-make.py): boot\<name>-boot.mp4 -> launcher/boot.mp4, and its loop point
[ -f D:/oasis-tools/android/boot/$G-boot.mp4 ] && timeout 120 "$A" push D:/oasis-tools/android/boot/$G-boot.mp4 $P/launcher/boot.mp4 >/dev/null 2>&1
# boot.txt (a loop point) is NOT pushed: with it the film loops instead of handing over to the menu (God of War, 2026-12-25). Deadlocked has its own.
timeout 15 "$A" shell "ls $P/launcher | wc -l; ls $P | tr '\n' ' '"
