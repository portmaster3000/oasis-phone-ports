#!/bin/bash
# full-proof.sh <game> <N>   Proves a FULL app (build-full.sh) on the phone, home screen in front only: installs it, asks its own screen
# to unpack the data carried inside (--ez asset true), waits for "installed", closes; then one muted game start with the .iso set aside
# under another name (picture, speed), closes, name put back. Card md5 before and after. Presses START once inside our own game only.
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; g=$1; D=/sdcard/Android/data/com.oasis.$g/files
timeout 15 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "sec.android.app.launcher" || { echo "HE HAS THE PHONE"; exit 3; }
timeout 15 "$A" shell "ps -A | grep -c 'oasis.*:game'" | grep -q "^0" || { echo "a game of ours is running"; exit 3; }
timeout 400 "$A" install -r D:/oasis-tools/android/full/oasis-$g-full-build$2.apk | tail -1
timeout 15 "$A" shell "dumpsys package com.oasis.$g | grep lastUpdateTime; md5sum $D/$g-card.ps2 | cut -c1-32; df -h /sdcard | tail -1" | cut -c1-80
timeout 15 "$A" logcat -c; timeout 15 "$A" shell "am start -n com.oasis.$g/.DataSetup --ez asset true" | tail -1 | cut -c1-70
sleep 6; MSYS_NO_PATHCONV= bash $T/shot.sh D:/oasis-tools/android/shots/$g/full-unpack.png >/dev/null 2>&1
for i in $(seq 1 30); do sleep 6; timeout 15 "$A" logcat -d -s OASiSDATA | grep -q "installed\|Not copied" && break; done
timeout 15 "$A" logcat -d -s OASiSDATA | tail -3 | cut -c50-220
sleep 3; timeout 15 "$A" shell "am force-stop com.oasis.$g; find $D/pack -type f | wc -l; ls $D | tr '\n' ' '"
timeout 15 "$A" logcat -d -s OASiSDATA | grep -q "installed" || { echo "NOT unpacked: stop"; exit 4; }
MSYS_NO_PATHCONV= bash $T/cool.sh | tail -1 | cut -c1-70
timeout 20 "$A" shell "mv $D/$g.iso $D/$g.iso.off && ls $D | grep -c '\.iso$'"
MSYS_NO_PATHCONV= HOLD=400 bash $T/app-play.sh $g full w45 shot 108 w12 shot fps 2>&1 | grep "closed\|pictures per\|HE HAS\|another" | cut -c1-100
timeout 20 "$A" shell "mv $D/$g.iso.off $D/$g.iso; ls $D | grep iso; md5sum $D/$g-card.ps2 | cut -c1-32; dumpsys window | grep mCurrentFocus | cut -c1-90"
timeout 20 "$A" logcat -d | grep "disc image\|port ended" | tail -2 | cut -c60-200
