#!/bin/bash
# TEST (muted), casual play from the very start: native FFX app -> title -> NEW GAME -> A every ~3 s for $1 rounds (default 100),
# a picture every 20 rounds, then what the game's log says. Every press and picture goes through key.sh / shot.sh (they refuse
# when our app is not in front: the run ends at once then).
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; K=/d/oasis-tools/android/key.sh; S=/d/oasis-tools/android/shots/ffx-native
F=/storage/emulated/0/Android/data/com.oasis.ffx/files
timeout 20 "$A" shell "am force-stop com.oasis.ffx; am start -n com.oasis.ffx/.GameActivity --ez mute true $FFXEXTRA" >/dev/null
sleep 30; bash $K 108 || exit 3; sleep 6; bash /d/oasis-tools/android/shot.sh $S/play-00-title.png
bash $K 19 || exit 3; sleep 1; bash $K 96 || exit 3; sleep 8
for i in $(seq 1 ${1:-100}); do bash $K 96 || { echo "STOPPED at round $i: our game is not in front"; break; }; sleep 3
  [ $((i % 20)) -eq 0 ] && bash /d/oasis-tools/android/shot.sh $S/play-$(printf %02d $((i/20))).png; done
timeout 20 "$A" shell "run-as com.oasis.ffx sh -c 'L=\$(ls -t $F/quick/logs/* | head -1); grep -iE \"missing code|crash\\]|halted|state\\] quick save\" \$L | tail -6 | cut -c1-220; echo lines \$(grep -c . \$L)'"
timeout 20 "$A" shell "dumpsys battery | grep temperature"
echo DONE
