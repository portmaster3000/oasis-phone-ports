#!/bin/bash
# One game, one run, real pacing: usage  pace.sh <label> <seconds> <game path on the phone> [extra am-start args]
# Prints one line per 10 s window from our pacing recorder (emulated frames "tick", pictures sent "pres") and takes
# a picture of the phone at each window so every number can be matched to what was on screen.
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
L=$1; SECS=$2; G=$3; X=$4
S=/d/oasis-tools/android/shots/pace-$L; mkdir -p $S
T=$(timeout 25 "$A" shell "dumpsys activity activities | grep topResumedActivity" | tr -d '\r')
timeout 25 "$A" shell am force-stop com.oasis.ps2; sleep 2; timeout 25 "$A" logcat -c
timeout 25 "$A" shell "am start -n com.oasis.ps2/.GameActivity --ez test true --ez mute true --es game '$G' $X" >/dev/null
t=0
while [ $t -lt $SECS ]; do
  sleep 10; t=$((t+10))
  [ "$SHOTS" = "1" ] && bash /d/oasis-tools/android/shot.sh $S/t$t.png
  timeout 25 "$A" logcat -d -s OASiS:V | grep STATS | tail -5 | sed 's/.*speed=\([0-9]*\).*internal=\([0-9.]*\).*ee=\([0-9]*\) gs=\([0-9]*\).*tick_max=\([0-9.]*\) ticks=\([0-9]*\) tick_late=\([0-9]*\) pres_max=\([0-9.]*\) pres=\([0-9]*\) pres_late=\([0-9]*\).*/\1 \2 \3 \4 \5 \6 \7 \8 \9/' \
   | awk -v t=$t -v l=$L '{n++; sp+=$1; fps=$2; ee+=$3; gs+=$4; if($5>tm)tm=$5; tk+=$6; tl+=$7; if($8>pm)pm=$8; pr+=$9} END{printf "%s t=%3ds speed=%.0f%% game_fps=%.0f ee=%.0f%% gs=%.0f%% | emulated frames: %d in 10 s, longest gap %.1f ms, late %d | pictures: %d, longest gap %.1f ms\n", l,t,sp/n,fps,ee/n,gs/n,tk,tm,tl,pr,pm}'
done
echo "thermal: $(timeout 25 "$A" shell "dumpsys thermalservice | grep -m1 -o 'Thermal Status: [0-9]'" | tr -d '\r')"
