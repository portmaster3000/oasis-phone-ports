#!/bin/bash
# app-launcher.sh <name> <tag> <step>...   LAUNCHER test of a new port's app on his phone (not a game test): opens the pre-launcher MUTED
# (only when the home screen is in front), then for each step: a number = wait seconds, "shot" = a picture (shots\<name>\<tag>-N.png),
# anything else = key.sh keycodes (20 down, 19 up, 21 left, 22 right, 96 A, 97 B). RULE: a picture before every A; never A on a row that
# starts the game (this script cannot know the row: the caller checks its pictures). Closes the app at the end if it is still in front.
export MSYS_NO_PATHCONV=1; A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; T=/d/oasis-tools/android; G=$1; N=$2; shift 2; mkdir -p $T/shots/$G
source $T/phone-lock.sh 2>/dev/null
F=$(timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus")
echo "$F" | grep -q "sec.android.app.launcher\|com.oasis.$G/com.oasis.$G.LauncherActivity\|=null" || { echo "HE HAS THE PHONE: $F"; exit 3; }
timeout 20 "$A" shell "ps -A -o NAME | grep -c ':game'" | grep -q "^0" || { echo "A GAME IS RUNNING: not touched"; exit 3; }
timeout 20 "$A" shell "am force-stop com.oasis.$G; am start -n com.oasis.$G/.LauncherActivity --ez mute true" | tail -1
i=0
for s in "$@"; do
  case "$s" in shot) i=$((i+1)); bash $T/shot.sh "D:/oasis-tools/android/shots/$G/$N-$i.png" || break;;
    [0-9]|[0-9][0-9]) [ ${#s} -le 2 ] && [ "$s" -lt 19 ] && { sleep $s; continue; }; bash $T/key.sh $s || break; sleep 1;;
    *) bash $T/key.sh $s || break; sleep 1;; esac
done
timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "com.oasis.$G/com.oasis.$G.LauncherActivity" && timeout 20 "$A" shell "am force-stop com.oasis.$G" && echo closed
