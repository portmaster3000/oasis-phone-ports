#!/bin/bash
# app-run.sh <name> <tag> <sec> [sec...]   FIRST RUNS of a new port's app (com.oasis.<name>) on his phone: starts the game MUTED, only
# when the phone is free (home screen, or this same app in front and APP_MINE=1), takes pictures through shot.sh at the given seconds,
# saves the port's log lines. Sends NO button presses. One phone test at a time (phone-lock.sh). Run cool.sh first.
# Pictures: shots\<name>\<tag>-<sec>.png. Log: logs\<name>-run-<tag>.txt. Extra switches: APPENV="A=1;B=2". Leaves the game running if
# KEEP=1, else closes it (only the game this script started).
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; T=/d/oasis-tools/android; G=$1; N=$2; shift 2; mkdir -p $T/shots/$G
source $T/phone-lock.sh 2>/dev/null
F=$(timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus")
echo "$F" | grep -q "GameActivity" && [ -z "$APP_MINE" ] && { echo "A GAME IS RUNNING (his?): not touched"; exit 3; }
echo "$F" | grep -q "sec.android.app.launcher\|com.oasis.$G/\|=null" || { echo "HE HAS THE PHONE: $F"; exit 3; }
timeout 20 "$A" shell "pidof com.oasis.ffx:game com.oasis.kh:game com.oasis.deadlocked:game com.oasis.azkaban:game com.oasis.jak" | grep -q . && { echo "ANOTHER GAME OF OURS IS RUNNING: not touched"; exit 3; }
timeout 20 "$A" logcat -c
U=$(echo $G | tr a-z A-Z)
timeout 20 "$A" shell "am force-stop com.oasis.$G; am start -n com.oasis.$G/.GameActivity --ez mute true --ez teststick true --es env \"${APPENV:-PS2_EE_LIVE_VERBOSE=1}\"" | tail -1
t0=$(date +%s)
for s in "$@"; do
  while [ $(( $(date +%s) - t0 )) -lt $s ]; do sleep 1; done
  bash $T/shot.sh "D:/oasis-tools/android/shots/$G/$N-$s.png" || break
done
timeout 30 "$A" logcat -d -v brief | grep -a "OASiS$U\|OASiSDL\|OASiSHP3\|DEBUG   \|libc    \|AndroidRuntime" | cut -c1-260 > $T/logs/$G-run-$N.txt
wc -l < $T/logs/$G-run-$N.txt
if [ -z "$KEEP" ]; then timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "com.oasis.$G/" && timeout 20 "$A" shell "am force-stop com.oasis.$G" && echo closed; fi
