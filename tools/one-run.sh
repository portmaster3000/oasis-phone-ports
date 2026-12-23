#!/bin/bash
# 2026-12-23: ONE muted measuring run of one of our apps from its own auto-save: one-run.sh <package> <fps script> <label> "<am extras>"
# Phone must be free (home screen, no game of ours) and cool (thermal 0, asked each minute, at most 6 min); 45 s to load, picture, 10 s rate,
# game closed. Sends no buttons. Result line appended to logs\one-run.txt; picture shots\one-run\<label>.png
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; R=$T/logs/one-run.txt; mkdir -p $T/shots/one-run
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "$3: phone not free" >> $R; exit 0;; esac
for i in 1 2 3 4 5 6; do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "$3: phone not cool ($t)" >> $R; exit 0; }
$A shell "am start -n $1/.GameActivity --ez mute true --ez continue true $4" > /dev/null; sleep 45
bash $T/shot.sh D:/oasis-tools/android/shots/one-run/$3.png > /dev/null 2>&1
echo "$(date +%H:%M) $(bash $T/$2 10 "$3:" | head -1)" >> $R
$A shell "am force-stop $1"
