#!/bin/bash
# FIRST RUNS of the Kingdom Hearts app on his phone: starts the game MUTED (only when the phone is free: home screen or our own app in
# front), takes pictures through shot.sh at the given seconds, and saves the port's log lines. Usage: dl-run.sh <name> <sec> [sec...]
# Sends no button presses. Pictures: shots\kh-native\<name>-<sec>.png. Log: logs\kh-run-<name>.txt
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; T=/d/oasis-tools/android; N=$1; shift; mkdir -p $T/shots/kh-native
F=$(timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus")
echo "$F" | grep -q "GameActivity" && [ -z "$HP3_MINE" ] && { echo "A GAME IS RUNNING (his?): not touched. HP3_MINE=1 only when this test started it"; exit 3; }
echo "$F" | grep -q "sec.android.app.launcher\|com.oasis.kh\|com.oasis.azkaban\|com.oasis.deadlocked.LauncherActivity\|com.oasis.ffx.LauncherActivity\|=null" || { echo "HE HAS THE PHONE: $F"; exit 3; }
timeout 20 "$A" logcat -c
timeout 20 "$A" shell "am force-stop com.oasis.kh; am start -n com.oasis.kh/.GameActivity --ez mute true --ez teststick true --es env \"${HP3ENV:-PS2_EE_LIVE_VERBOSE=1}\" $XTRA" | tail -1
t0=$(date +%s)
for s in "$@"; do
  while [ $(( $(date +%s) - t0 )) -lt $s ]; do sleep 1; done
  bash $T/shot.sh "D:/oasis-tools/android/shots/kh-native/$N-$s.png" || break
done
timeout 30 "$A" logcat -d -v brief | grep -a "OASiSKH\|OASiSHP3\|OASiSDL\|DEBUG   \|libc    \|AndroidRuntime" | cut -c1-260 > $T/logs/kh-run-$N.txt
wc -l < $T/logs/kh-run-$N.txt
