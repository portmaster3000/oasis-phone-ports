#!/bin/bash
# TEST of the scene skip on Kingdom Hearts (phone, muted): New Game, into the opening film, then HOLD START 1.5 s; pictures every 10 s and the
# port's frame count from the app's log lines show how fast the film passes and where the game stands after. Usage: kh-skip.sh <name>
T=/d/oasis-tools/android; N=$1; S="D:/oasis-tools/android/shots/kh-native/$N"; A=$T/sdk/platform-tools/adb.exe
MSYS_NO_PATHCONV=1 $A shell "dumpsys thermalservice | grep -m1 'Thermal Status'"
bash $T/kh-run.sh $N 28 | tail -1 || exit 3
for i in 1 2 3 4; do bash $T/key.sh 96 || exit 3; sleep 5; done
sleep 25; bash $T/shot.sh "$S-a-film.png" || exit 3
HOLD=1500 bash $T/key.sh 108 || exit 3
for i in b c d e f g; do sleep 10; bash $T/shot.sh "$S-$i.png" || exit 3; done
bash $T/key.sh 97; sleep 3; bash $T/kh-fps.sh 6 "after the skip was ended by a press:"; bash $T/shot.sh "$S-h-after.png"
MSYS_NO_PATHCONV=1 timeout 30 $A logcat -d -v time | grep -a "scene skip" | cut -c1-120
cd $T/tools-java; "/c/Program Files/Eclipse Adoptium/jdk-25.0.5.8-hotspot/bin/java" Sheet.java $S-sheet.png 4 2 $(ls $T/shots/kh-native/$N-[a-h]*.png | sed 's|^/d/|D:/|')
