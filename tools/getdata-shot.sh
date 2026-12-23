#!/bin/bash
# getdata-shot.sh <game>...   For each app (home screen in front only): installs the newest build (push-launcher.sh), opens its
# "Get game data" screen, takes shots\<game>\getdata.png, closes the app, prints the update time and the card's md5. Presses nothing.
T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe
for g in "$@"; do
  D=/sdcard/Android/data/com.oasis.$g/files
  MSYS_NO_PATHCONV=1 timeout 15 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "sec.android.app.launcher" || { echo "HE HAS THE PHONE: stop at $g"; exit 3; }
  timeout 240 bash $T/push-launcher.sh $g >/dev/null 2>&1
  MSYS_NO_PATHCONV=1 timeout 15 "$A" shell "am start -n com.oasis.$g/.DataSetup" >/dev/null 2>&1; sleep 4
  timeout 30 bash $T/shot.sh D:/oasis-tools/android/shots/$g/getdata.png >/dev/null 2>&1
  echo "$g: $(MSYS_NO_PATHCONV=1 timeout 15 "$A" shell "dumpsys window | grep mCurrentFocus | grep -o 'oasis[a-zA-Z./]*'; am force-stop com.oasis.$g; dumpsys package com.oasis.$g | grep lastUpdateTime | cut -c1-40; md5sum $D/$g-card.ps2 | cut -c1-32" | tr '\n' ' ')"
  sleep 2
done
