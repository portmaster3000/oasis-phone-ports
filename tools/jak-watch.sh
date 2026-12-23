#!/bin/bash
# READ-ONLY watch of the Jak game's own log while HE plays (his word 2026-12-22: "watch the log well i play it ... help track error
# hiding in the game"). It only reads files/log.txt through run-as: no key, no picture, no start, no stop. Every 90 s it prints the
# kinds of error/warning lines not seen before (numbers folded to N), with the log time, and at the end the session's pace.
#   bash jak-watch.sh <label> [rounds=6]
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; L=D:/jak-android/watch-$1.log; SEEN=D:/jak-android/watch-seen.txt; touch $SEEN
for r in $(seq 1 ${2:-6}); do
  [ -z "$($A shell 'pidof com.oasis.jak:game' | tr -d '\r')" ] && { echo "game not running (round $r)"; break; }
  $A shell "run-as com.oasis.jak cat files/log.txt" | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g' > $L
  grep -a -i "error\|warn\|fail\|assert\|stall\|missing\|could not\|unknown" $L | grep -a -v "Packing\|pace:" | while IFS= read -r line; do
    k=$(echo "$line" | sed -e 's/^\[[0-9:]*\] //' -e 's/[0-9]\+/N/g' | cut -c1-150)
    grep -qxF -- "$k" $SEEN || { echo "$k" >> $SEEN; echo "NEW $(echo "$line" | cut -c1-190)"; }
  done
  [ $r -lt ${2:-6} ] && sleep 90
done
grep -a "pace:" $L | tail -12 | sed 's/.*pace: 300 frames in //' | cut -c1-90
