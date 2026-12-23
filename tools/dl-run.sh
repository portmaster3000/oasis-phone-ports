#!/bin/bash
# FIRST RUNS of the Deadlocked app on his phone: starts the game MUTED (only when the phone is free: home screen or our own app in
# front), takes pictures through shot.sh at the given seconds, and saves the port's log lines. Usage: dl-run.sh <name> <sec> [sec...]
# Sends no button presses. Pictures: shots\dl-native\<name>-<sec>.png. Log: logs\dl-run-<name>.txt
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; T=/d/oasis-tools/android; N=$1; shift; mkdir -p $T/shots/dl-native
F=$(timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus")
echo "$F" | grep -q "GameActivity" && [ -z "$DL_MINE" ] && { echo "A GAME IS RUNNING (his?): not touched. DL_MINE=1 only when this test started it"; exit 3; }
echo "$F" | grep -q "sec.android.app.launcher\|com.oasis.deadlocked\|com.oasis.ffx.LauncherActivity\|=null" || { echo "HE HAS THE PHONE: $F"; exit 3; }
timeout 20 "$A" logcat -c
timeout 20 "$A" shell "am force-stop com.oasis.deadlocked; am start -n com.oasis.deadlocked/.GameActivity --ez mute true --ez teststick true --es env \"${DLENV:-PS2_EE_LIVE_VERBOSE=1}\" $XTRA" | tail -1
t0=$(date +%s)
for s in "$@"; do
  while [ $(( $(date +%s) - t0 )) -lt $s ]; do sleep 1; done
  bash $T/shot.sh "D:/oasis-tools/android/shots/dl-native/$N-$s.png" || break
done
timeout 30 "$A" logcat -d -v brief | grep -a "OASiSDL\|DEBUG   \|libc    \|AndroidRuntime" | cut -c1-260 > $T/logs/dl-run-$N.txt
wc -l < $T/logs/dl-run-$N.txt
