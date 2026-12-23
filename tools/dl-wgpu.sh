#!/bin/bash
# 2026-12-23: Deadlocked at Drawing size $1 on the phone with the drawing thread's own timer (PS2_GPU_WGPU_TIME=120, gpu.cpp 250: time inside
# each kind of wgpu call). One muted run, phone free and cool first, game closed after. Result: logs\dl-wgpu-$1x.txt
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; P=/data/user/0/com.oasis.deadlocked/files; R=$T/logs/dl-wgpu-$1x.txt
for i in $(seq 1 30); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "not cool ($t): not run" > $R; exit 0; }
$A logcat -c
DLENV="PS2_SCALE=$1;PS2_DL_WIDE=1;PS2_PICTURE_ASPECT=2.1666667;PS2_EE_LIVE=$P/ee-live-fill;PS2_GPU_WGPU_TIME=120${2:+;$2}" bash $T/dl-play.sh wgpu$1 2>&1 | grep -a "pictures per second\|refus\|not" > $R
$A logcat -d -v brief | grep -a "wgpu-time\|gpu-profile" | tail -6 >> $R
$A shell "am force-stop com.oasis.deadlocked; dumpsys thermalservice | grep -m1 'Thermal Status'" >> $R; echo done >> $R
