#!/bin/bash
# app-play.sh <name> <tag> <step>...   PLAY test of a new port's app on his phone: starts the game MUTED (only from the home screen, no
# other game of ours running; run cool.sh first), then for each step: N (1-18 or "wNN") = wait seconds, shot = picture
# (shots\<name>\<tag>-N.png), fps = app-fps.sh for 10 s into logs\<name>-play-<tag>.fps, else key.sh keycodes (96 A=cross, 97 B=circle,
# 99 X=square, 100 Y=triangle, 108 START, 109 SELECT, 19/20/21/22 d-pad). Stops pressing the moment key.sh/shot.sh refuse (he took over)
# and then closes NOTHING. Otherwise closes the game it started. Log lines: logs\<name>-play-<tag>.txt
export MSYS_NO_PATHCONV=1; A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; T=/d/oasis-tools/android; G=$1; N=$2; shift 2; mkdir -p $T/shots/$G
source $T/phone-lock.sh 2>/dev/null
F=$(timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus")
echo "$F" | grep -q "sec.android.app.launcher\|=null" || { echo "HE HAS THE PHONE: $F"; exit 3; }
timeout 20 "$A" shell "ps -A -o NAME | grep -c ':game'" | grep -q "^0" || { echo "A GAME IS RUNNING: not touched"; exit 3; }
timeout 20 "$A" logcat -c; U=$(echo $G | tr a-z A-Z); : > $T/logs/$G-play-$N.fps
timeout 20 "$A" shell "am force-stop com.oasis.$G; am start -n com.oasis.$G/.GameActivity --ez mute true --ez teststick true --es env \"${APPENV:-PS2_EE_LIVE_VERBOSE=1}\"" | tail -1
i=0; mine=1
for s in "$@"; do
  case "$s" in
    shot) i=$((i+1)); bash $T/shot.sh "D:/oasis-tools/android/shots/$G/$N-$i.png" || { mine=0; break; };;
    fps) bash $T/app-fps.sh $G 10 "after shot $i:" >> $T/logs/$G-play-$N.fps || { mine=0; break; };;
    w*) sleep ${s#w};;
    [1-9]|1[0-8]) sleep $s;;
    *) bash $T/key.sh $s || { mine=0; break; }; sleep 1;;
  esac
done
timeout 30 "$A" logcat -d -v brief | grep -a "OASiS$U\|OASiSDL\|DEBUG   \|libc    \|AndroidRuntime" | cut -c1-260 > $T/logs/$G-play-$N.txt
cat $T/logs/$G-play-$N.fps
[ $mine = 1 ] && timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "com.oasis.$G/" && timeout 20 "$A" shell "am force-stop com.oasis.$G" && echo closed
