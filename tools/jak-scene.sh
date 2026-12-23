#!/bin/bash
# Jak scene-selector / cheat test: starts the game straight at a continue point (no save loaded, auto-save off), pictures, pace.
# His settings file (pc-settings.gc, where the game keeps cheats) is copied before and put back after, so a test changes nothing of his.
#   bash jak-scene.sh <label> <continue name> <seconds> [cheats_on bits]      sound on unless JAK_MUTE="--ez mute true"
[ -z "$PHONE_LOCK_HELD" ] && . /d/oasis-tools/android/phone-lock.sh; export PHONE_LOCK_HELD=1
export MSYS_NO_PATHCONV=1
T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; L=$1
F=$($A shell "dumpsys window | grep mCurrentFocus"); case "$F" in *com.sec.android.app.launcher*|*null*) ;; *) echo "phone busy: $F"; exit 0;; esac
[ -n "$($A shell 'ps -A | grep oasis')" ] && { echo "our app is running: not testing"; exit 0; }
bash $T/cool.sh 2>&1 | tail -1
S=files/cfg/OpenGOAL/jak1/settings
$A shell "run-as com.oasis.jak cp $S/pc-settings.gc $S/pc-settings.test-backup"
$A shell "am start -n com.oasis.jak/.GameActivity $JAK_MUTE --es scene $2 --es cheats_on ${4:-0}" | tail -1
P=0; i=0; for t in 14 22 $3; do sleep $((t-P)); P=$t; bash $T/shot.sh D:/oasis-tools/android/shots/jak-$L-$i.png | tail -1; i=$((i+1)); done
echo "screen: $($A shell "dumpsys display | grep -m1 mActiveRenderFrameRate" | tr -d '\r')  battery: $($A shell "dumpsys battery | grep '^  temperature'" | tr -d '\r')"
$A shell "run-as com.oasis.jak cat files/log.txt" | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g' > D:/jak-android/app-$L.log
{ . /d/oasis-tools/android/his-pad.sh; if his_pad; then echo "HE TOOK THE TEST OVER (controller connected): game left running, nothing closed"; else $A shell "am force-stop com.oasis.jak"; fi; }
$A shell "run-as com.oasis.jak cp $S/pc-settings.test-backup $S/pc-settings.gc; run-as com.oasis.jak rm $S/pc-settings.test-backup; run-as com.oasis.jak cat $S/oasis-start.txt"
grep -a "OASiS\] start file\|less than 3" D:/jak-android/app-$L.log | sort | uniq -c | cut -c1-150
grep -a "pace:" D:/jak-android/app-$L.log | sed -e 's/.*pace: 300 frames in //' -e 's/; target.*//' | cut -c1-90
cd $T/shots; /d/oasis-tools/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe -y -loglevel error -i jak-$L-0.png -i jak-$L-1.png -i jak-$L-2.png -filter_complex "[0]scale=780:360[a];[1]scale=780:360[b];[2]scale=780:360[c];[a][b][c]vstack=3" jak-$L-sheet.png
