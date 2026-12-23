#!/bin/bash
# Staged test of a Jak game on the phone: start it, then at each given second press keys (through jkey.sh) and take a picture 2 s later.
#   bash jak-steps.sh <label> <game> <end second> "<sec>:<keycodes> <sec>:<keycodes> <sec>:- ..."   ("-" = picture only)
# Sound on unless JAK_MUTE is set. Checks the phone is free, cools first, closes the app at the end, builds a picture sheet.
[ -z "$PHONE_LOCK_HELD" ] && . /d/oasis-tools/android/phone-lock.sh; export PHONE_LOCK_HELD=1
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; L=$1; G=$2; E=$3
F=$($A shell "dumpsys window | grep mCurrentFocus"); case "$F" in *com.sec.android.app.launcher*|*null*) ;; *) echo "phone busy: $F"; exit 2;; esac
[ -n "$($A shell 'ps -A | grep oasis')" ] && { echo "one of our apps is running: not testing"; exit 2; }
bash $T/cool.sh 2>&1 | tail -1
$A logcat -c; $A shell "am start -n com.oasis.jak/.GameActivity --es game $G $JAK_MUTE $JAK_EXTRAS" | tail -1
P=0; N=0; IN=""
for st in $4; do t=${st%%:*}; k=${st#*:}; sleep $((t-P)); P=$((t+2))
  [ "$k" != "-" ] && bash $T/jkey.sh ${k//,/ } 2>&1 | tail -1
  sleep 2; bash $T/shot.sh D:/oasis-tools/android/shots/jak-$L-$N.png 2>&1 | tail -1; IN="$IN -i shots/jak-$L-$N.png"; N=$((N+1)); done
sleep $((E-P)); $A shell "run-as com.oasis.jak cat files/log.txt" | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g' > /d/jak-android/app-$L.log
$A logcat -d | grep -E "Fatal signal" | tail -2 | cut -c1-200; { . /d/oasis-tools/android/his-pad.sh; if his_pad; then echo "HE TOOK THE TEST OVER (controller connected): game left running, nothing closed"; else $A shell "am force-stop com.oasis.jak"; fi; }
cd $T; FC=""; for i in $(seq 0 $((N-1))); do FC="$FC[$i]scale=780:-1[s$i];"; done; for i in $(seq 0 $((N-1))); do FC="$FC[s$i]"; done
D:/oasis-tools/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe -y -loglevel error $IN -filter_complex "${FC}vstack=$N" shots/jak-$L-sheet.png
grep -a "pace:" /d/jak-android/app-$L.log | sed 's/.*pace: //;s/; target.*//' | tail -5
