#!/bin/bash
# 2026-12-23: Deadlocked full screen with the 2D squeeze (PS2_UI_SQUEEZE=$1, one-run switch), muted, through the title into the station
# (dl-play.sh's own presses and pictures), picture rate, game closed. Installs build 24 first when the phone is free. Result logs\dl-sq-$2.txt
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; P=/data/user/0/com.oasis.deadlocked/files; R=$T/logs/dl-sq-$2.txt
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "phone not free" > $R; exit 0;; esac
env -u MSYS_NO_PATHCONV $A install -r D:/oasis-deadlocked-android/app/build/outputs/apk/debug/app-debug.apk 2>&1 | tail -1 > $R
for i in $(seq 1 8); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "not cool ($t)" >> $R; exit 0; }
DLENV="PS2_SCALE=1;PS2_DL_WIDE=1;PS2_PICTURE_ASPECT=2.1666667;PS2_EE_LIVE=$P/ee-live-fill${1:+;PS2_UI_SQUEEZE=$1}" bash $T/dl-play.sh sq$2 2>&1 | grep -a "pictures per second\|refus" >> $R
$A shell "am force-stop com.oasis.deadlocked; dumpsys thermalservice | grep -m1 'Thermal Status'" >> $R; echo done >> $R
