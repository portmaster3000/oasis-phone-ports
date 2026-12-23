#!/bin/bash
# Fast disc (EmuCore/Speedhacks fastCDVD) off against on, FFX from boot, A,B,A,B, muted, setting for that run only.
# Measured: seconds from start until the opening 3D scene is running, marked by the first 2 s sample where the
# EE thread is over 35 % (pace run 22:33: logos/loading sit at 16-33 %, the scene at 37-44 %). Logos are fixed
# length, so a difference is disc loading. Resolution 2 s (the STATS interval).
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
G=/storage/emulated/0/Android/data/com.oasis.ps2/files/test-games/ffx-TEST-COPY.iso
OUT=/d/oasis-tools/android/logs/ab-fastdisc-$(date +%H%M).txt; : > $OUT
for round in 1 2; do for v in false true; do
  timeout 20 "$A" shell am force-stop com.oasis.ps2; sleep 2; timeout 20 "$A" logcat -c
  timeout 20 "$A" shell "am start -n com.oasis.ps2/.GameActivity --ez test true --ez mute true --es game $G --es set 'EmuCore/Speedhacks|fastCDVD|$v'" >/dev/null
  sleep 95
  timeout 25 "$A" logcat -d -s OASiS:V | grep STATS | sed 's/.* ee=\([0-9]*\) .*tick_late=\([0-9]*\).*/\1 \2/' \
   | awk -v v=$v '{n++; late+=$2; if(!hit && $1>35){hit=n*2}} END{printf "fastCDVD=%-5s scene reached at about %d s (0 = not within the run), samples=%d, late emulated frames in the whole run=%d\n", v,hit,n,late}' >> $OUT
  timeout 25 "$A" logcat -d -s OASiS:V | grep -m1 "SET \[" | cut -c32-120 >> $OUT
done; done
timeout 20 "$A" shell am force-stop com.oasis.ps2; sleep 1; timeout 20 "$A" shell am start -n com.oasis.ps2/.LibraryActivity >/dev/null
echo DONE >> $OUT; cat $OUT
