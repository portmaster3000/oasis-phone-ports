#!/bin/bash
# OVERNIGHT 2026-12-22: first phone checks of the Full screen (19.5:9) switch in FFX and Kingdom Hearts. One muted run each, from the newest
# auto-save COPY inside our app (--ez continue true) with the one-run test switch (--ez testfull true): his saved settings are not touched,
# no button is pressed, two pictures, Android's picture rate, the game closed after. Before anything: waits for the Deadlocked size script to end;
# before each run: phone free (home screen in front, no game process) and thermal status 0 (asked once a minute, at most 40 min).
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; R=$T/logs/wide-night.txt
while ps -ef | grep -v grep | grep -q "dl-scale-cost"; do sleep 20; done
run() { # package, activity-less name, apk folder, shots folder, fps script
  pk=$1; d=$2; S=$T/shots/$3; mkdir -p $S
  for i in $(seq 1 40); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
  [ "$t" = "0" ] || { echo "$pk: phone did not cool (status $t), not run" >> $R; return; }
  F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r')
  case "$F" in *sec.android.app.launcher*0) ;; *) echo "$pk: phone not free ($F), not run" >> $R; return;; esac
  env -u MSYS_NO_PATHCONV $A install -r D:/oasis-$d-android/app/build/outputs/apk/debug/app-debug.apk 2>&1 | tail -1 >> $R
  $A shell "am force-stop $pk; am start -n $pk/.GameActivity --ez mute true --ez continue true --ez testfull true" > /dev/null
  sleep 25; bash $T/shot.sh "D:/oasis-tools/android/shots/$3/wide-night-1.png" || { echo "$pk: not in front at 25 s" >> $R; return; }
  $A shell "dumpsys SurfaceFlinger --timestats -clear -enable" > /dev/null; sleep 10
  fps=$($A shell "dumpsys SurfaceFlinger --timestats -dump" | grep -a -A12 "$pk" | grep -a -m1 averageFPS | tr -d '\r')
  bash $T/shot.sh "D:/oasis-tools/android/shots/$3/wide-night-2.png"
  echo "$(date +%H:%M) $pk full screen from its auto-save: $fps; log: $($A logcat -d -v brief | grep -a -c 'no library serves\|missing code')" >> $R
  $A shell "am force-stop $pk"
}
run com.oasis.ffx ffx ffx-native
run com.oasis.kh kh kh-native
echo "$(date +%H:%M) done" >> $R
