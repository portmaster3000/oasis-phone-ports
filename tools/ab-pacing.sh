#!/bin/bash
# FFX's doubled frames: which of two things changes them? Back to back, twice round (his rule for speed compares).
#   base  = as the app is          hz60 = ask the screen for 60 Hz for the game's surface
#   adpf  = Android's performance hint on        both = the two together
# Same game, same 55 s from boot, muted, settings for that run only. One result line per run, written at once.
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
G=${GAME:-/storage/emulated/0/Android/data/com.oasis.ps2/files/test-games/ffx-TEST-COPY.iso}
OUT=/d/oasis-tools/android/logs/ab-pacing-$(date +%H%M).txt; : > $OUT
T=$("$A" shell "dumpsys activity activities | grep topResumedActivity" | tr -d '\r')
case "$T" in *GameActivity*) echo "a game is open on the phone: not touching it" | tee -a $OUT; exit 1;; esac
"$A" install -r "D:/oasis-ps2/app/build/outputs/apk/debug/app-debug.apk" 2>&1 | tail -1 >> $OUT
for round in 1 2; do for v in base hz60 adpf both; do
  X=""; case $v in hz60) X="--ef hz 60";; adpf) X="--ez adpf true";; both) X="--ef hz 60 --ez adpf true";; esac
  "$A" shell am force-stop com.oasis.ps2; sleep 2; "$A" logcat -c
  "$A" shell "am start -n com.oasis.ps2/.GameActivity --ez test true --ez mute true --es game $G $X" >/dev/null
  sleep 55
  "$A" logcat -d -s OASiS:V > /d/oasis-tools/android/logs/ab-last.txt
  grep STATS /d/oasis-tools/android/logs/ab-last.txt | tail -n +4 | sed 's/.*frame_ms=\([0-9.]*\) worst_ms=\([0-9.]*\) api=\([A-Za-z]*\) ee=\([0-9]*\) gs=\([0-9]*\) vu=\([0-9]*\) gpu=\([0-9]*\).*/\1 \2 \3 \4 \5 \6 \7/' \
   | awk -v n=$v '{c++; m+=$1; if($2>w)w=$2; if($2>25)b++; api=$3; ee+=$4; gs+=$5; vu+=$6; gpu+=$7} END{printf "%-5s api=%s samples=%d mean_ms=%.2f worst_ms=%.1f samples_over_25ms=%d  ee=%.0f%% gs=%.0f%% vu=%.0f%% gpu=%.0f%%", n,api,c,m/c,w,b,ee/c,gs/c,vu/c,gpu/c}' >> $OUT
  echo "  screen=$("$A" shell "dumpsys display | grep -m1 -o 'renderFrameRate [0-9.]*'" 2>/dev/null | tr -d '\r')  thermal=$("$A" shell "dumpsys thermalservice | grep -m1 -o 'Thermal Status: [0-9]'" | tr -d '\r')" >> $OUT
  grep -m1 "TEST asked" /d/oasis-tools/android/logs/ab-last.txt | cut -c32-140 >> $OUT
  "$A" logcat -d | grep -i -m2 "adpf" | cut -c32-170 >> $OUT
done; done
"$A" shell am force-stop com.oasis.ps2; sleep 1; "$A" shell am start -n com.oasis.ps2/.LibraryActivity >/dev/null
echo DONE >> $OUT; cat $OUT
