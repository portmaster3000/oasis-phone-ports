#!/bin/bash
# OVERNIGHT 2026-12-22: WHY is Deadlocked 5 pictures/s at Drawing size 2x on the phone (40 at 1x)? One muted run at 2x with the port's own lag
# debugger (PS2_LAG=<file>, runtime\include\ps2\lag.hpp: where each frame's time goes), after the other queued runs, phone free and cool.
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; P=/data/user/0/com.oasis.deadlocked/files
while ps -ef | grep -v grep | grep -q "dl-scale-cost\|wide-night"; do sleep 20; done
for i in $(seq 1 40); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "not cool ($t): not run" > $T/logs/dl-lag-2x.txt; exit 0; }
DLENV="PS2_SCALE=2;PS2_DL_WIDE=1;PS2_PICTURE_ASPECT=2.1666667;PS2_EE_LIVE=$P/ee-live-fill;PS2_LAG=$P/lag-2x.txt" bash $T/dl-play.sh lag2x 2>&1 | grep -a "pictures per second" > $T/logs/dl-lag-2x.txt
$A shell "am force-stop com.oasis.deadlocked; run-as com.oasis.deadlocked sh -c 'tail -30 files/lag-2x.txt'" >> $T/logs/dl-lag-2x.txt
