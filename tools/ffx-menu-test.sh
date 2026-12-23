#!/bin/bash
# TEST (muted): native FFX app -> title -> NEW GAME -> through the opening to the first place Tidus walks -> open the main menu
# (Triangle) and picture it: his "Mods" entry should be above Sphere Grid. Every press and picture goes through key.sh / shot.sh.
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; K=/d/oasis-tools/android/key.sh; S=/d/oasis-tools/android/shots/ffx-native
F=/storage/emulated/0/Android/data/com.oasis.ffx/files
timeout 20 "$A" shell "am force-stop com.oasis.ffx; am start -n com.oasis.ffx/.GameActivity --ez mute true" >/dev/null
sleep 30; bash $K 108 || exit 3; sleep 6; bash /d/oasis-tools/android/shot.sh $S/menu-t1-title.png
bash $K 19 || exit 3; sleep 1; bash $K 96 || exit 3; sleep 8; bash /d/oasis-tools/android/shot.sh $S/menu-t2-after-newgame.png
for i in $(seq 1 ${1:-40}); do bash $K 96 || exit 3; sleep 3; done
bash /d/oasis-tools/android/shot.sh $S/menu-t3-before-menu.png
bash $K 100 || exit 3; sleep 4; bash /d/oasis-tools/android/shot.sh $S/menu-t4-main-menu.png
timeout 20 "$A" shell "run-as com.oasis.ffx sh -c 'L=\$(ls -t $F/quick/logs/* | head -1); grep -iE \"ffxmenu|gore|halt|stops the game|not in the build|missing\" \$L | tail -12 | cut -c1-220; grep -c . \$L'"
echo DONE
