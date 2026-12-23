#!/bin/bash
# pack-proof.sh <game> <wait s>   Proves on the phone that a port runs from its DATA PACK with no disc file: (home screen only) copies the
# pack (push-pack.sh), installs the newest build (push-launcher.sh), rests the phone (cool.sh), sets the .iso aside under another name
# for ONE muted start (picture shots\<game>\nodisc-1.png + speed), closes, puts the name back. Prints the card's md5 before and after and
# the "disc image ...: opens" line. The .iso is never removed (his word 2026-12-25: "keep the iso for later testing").
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; g=$1; D=/sdcard/Android/data/com.oasis.$g/files
timeout 15 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "sec.android.app.launcher" || { echo "HE HAS THE PHONE: $g not touched"; exit 3; }
echo "== $g free: $(timeout 15 "$A" shell "df -h /sdcard | tail -1" | awk '{print $4}')"
bash $T/push-pack.sh $g 2>&1 | tail -2 | cut -c1-100
timeout 20 "$A" shell "[ -f $D/pack/disc_manifest.tsv ] && echo pack-there" | grep -q pack-there || { echo "NO PACK on the phone: stop"; exit 4; }
MSYS_NO_PATHCONV= bash $T/push-launcher.sh $g | tail -1 | cut -c1-30
timeout 15 "$A" shell "dumpsys package com.oasis.$g | grep lastUpdateTime; md5sum $D/$g-card.ps2" | cut -c1-80
MSYS_NO_PATHCONV= bash $T/cool.sh | tail -1 | cut -c1-70
timeout 20 "$A" shell "mv $D/$g.iso $D/$g.iso.off && ls $D | grep -c '\.iso$'"
MSYS_NO_PATHCONV= HOLD=400 bash $T/app-play.sh $g nodisc w${2:-40} shot fps 2>&1 | grep "closed\|pictures per\|HE HAS\|another" | cut -c1-100
timeout 20 "$A" shell "mv $D/$g.iso.off $D/$g.iso; ls $D | grep iso; md5sum $D/$g-card.ps2; dumpsys window | grep mCurrentFocus" | cut -c1-100
timeout 20 "$A" logcat -d | grep "disc image\|port ended" | tail -2 | cut -c60-200
