#!/bin/bash
# Reach FFX's first walk (NEW GAME, Zanarkand) on the TEST COPY and watch the field-position candidate 0x562818
# (ffx-ps2\LEARNED.md: "most likely ... confirm it moves with the stick") through the hero link. Muted, read only.
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; P=/d/ring-gate-sources/tools/python/tools/python.exe
L="C:/Users/dusti/Documents/minecraft mods code by ai/projects/ps2-android/tools/oasis_link.py"
G=/storage/emulated/0/Android/data/com.oasis.ps2/files/test-games/ffx-TEST-COPY.iso
S=/d/oasis-tools/android/shots/hero-probe; mkdir -p $S; O=/d/oasis-tools/android/logs/hero-probe.txt; : > $O
timeout 20 "$A" shell am force-stop com.oasis.ps2; sleep 2
timeout 20 "$A" shell "am start -n com.oasis.ps2/.GameActivity --ez test true --ez mute true --es game $G" >/dev/null
timeout 20 "$A" forward tcp:28012 localabstract:oasis-ps2-link >/dev/null
sleep 45; bash /d/oasis-tools/android/key.sh 108 || exit 3; sleep 4; bash /d/oasis-tools/android/shot.sh $S/menu.png
bash /d/oasis-tools/android/key.sh 96 || exit 3; sleep 3
t=52
while [ $t -lt 420 ]; do
  # from 200 s on: tap Cross (skips text) on even steps, D-pad up/right on the others, so he walks if he can
  if [ $t -gt 200 ]; then if [ $((t % 20)) -lt 10 ]; then bash /d/oasis-tools/android/key.sh 19 19 22 22 || { echo "STOPPED: he has the phone" >> $O; exit 3; }; else bash /d/oasis-tools/android/key.sh 96 || { echo "STOPPED: he has the phone" >> $O; exit 3; }; fi; fi
  echo "t=$t $("$P" "$L" read 562818 3 2>&1 | tail -1) | ctl $("$P" "$L" read 311320 1 2>&1 | tail -1) | room $("$P" "$L" read 3162E0 1 2>&1 | tail -1)" >> $O
  [ $((t % 60)) -lt 5 ] && bash /d/oasis-tools/android/shot.sh $S/t$t.png
  sleep 4; t=$((t+5))
done
bash /d/oasis-tools/android/shot.sh $S/end.png
echo DONE >> $O
