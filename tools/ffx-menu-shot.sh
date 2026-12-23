#!/bin/bash
# 2026-12-23: FFX full screen from the auto-save, muted: picture, TRIANGLE (the game's menu), picture, DOWN, A is NOT pressed; game closed.
# Buttons only through key.sh, pictures only through shot.sh (both refuse unless our game is in front). $1 = extra am switches, $2 = label
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; S=D:/oasis-tools/android/shots/one-run; R=$T/logs/ffx-menu-$2.txt
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "phone not free" > $R; exit 0;; esac
for i in 1 2 3 4 5 6 7 8; do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "not cool ($t)" > $R; exit 0; }
$A shell "am start -n com.oasis.ffx/.GameActivity --ez mute true ${CONT---ez continue true} $1" > /dev/null; sleep 40
bash $T/key.sh 100 || { echo "not in front" > $R; exit 0; }; sleep 4; bash $T/shot.sh $S/ffx-menu-$2-1.png > /dev/null 2>&1
bash $T/key.sh 20; sleep 2; bash $T/shot.sh $S/ffx-menu-$2-2.png > /dev/null 2>&1
echo "$(bash $T/ffx-fps.sh 6 "menu $2:" | head -1)" > $R
$A shell "am force-stop com.oasis.ffx"; echo done >> $R
