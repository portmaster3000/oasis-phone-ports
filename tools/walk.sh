#!/bin/bash
# PLAYS ONE OF OUR GAMES ON HIS PHONE BY A LIST OF STEPS, muted, only when the phone is free (home screen, no game of ours) and cool (thermal 0),
# with a picture at every step, the picture rate at the end, the port's own log tail, and the game closed after. Every press goes through key.sh
# and every picture through shot.sh (both refuse unless OUR app is in front), so if he takes the phone the run just stops pressing.
# Usage: walk.sh <pkg> <label> "<am extras>" <fps script> step...     step = <sec> (picture at that second) or <sec>:<key code> (press, then picture)
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; P=$1; N=$2; X=$3; FPS=$4; shift 4; S=D:/oasis-tools/android/shots/walk; mkdir -p $T/shots/walk
bash $T/cool.sh || { echo "$N: not run"; exit 3; }   # free, cool AND the fastest core not capped (see cool.sh)
$A shell "am start -n $P/.GameActivity --ez mute true $X" > /dev/null; t0=$(date +%s); L=""
for st in "$@"; do s=${st%%:*}; k=""; [ "$st" != "$s" ] && k=${st#*:}
  while [ $(( $(date +%s) - t0 )) -lt $s ]; do sleep 0.5; done
  if [ -n "$k" ]; then bash $T/key.sh $k > /dev/null 2>&1 || { echo "$N: press refused at $s s (not our app in front): stopping"; break; }; sleep 1.2; fi
  bash $T/shot.sh $S/$N-$s.png > /dev/null 2>&1 && L="$L $S/$N-$s.png"
done
echo "$N: $(bash $T/$FPS 6 'end:' | head -1 | cut -c1-150)"
$A shell "ps -A -o NAME | grep -c ':game'" | tr -d '\r' | sed "s/^/$N: game processes alive at the end: /"
$A shell "am force-stop $P; dumpsys thermalservice | grep -m1 'Thermal Status'"
cd $T/tools-java; n=$(echo $L | wc -w); "/c/Program Files/Eclipse Adoptium/jdk-25.0.5.8-hotspot/bin/java" Sheet.java $S/$N-sheet.png 4 $(( (n + 3) / 4 )) $L
