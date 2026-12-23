#!/bin/bash
# TEST: Kingdom Hearts on his phone, muted, as a casual player: title, NEW GAME, the questions, the opening film (skipped with START if it can
# be), then the first place; pictures and Android's picture rate at each stop; at the end the port's own log from the phone.
# Every press goes through key.sh (refuses when he has the phone). Usage: kh-play.sh <name>. Uses a NEW test card state only inside our app.
T=/d/oasis-tools/android; N=$1; S="D:/oasis-tools/android/shots/kh-native/$N"
bash $T/kh-run.sh $N 28 | tail -1 || exit 3
bash $T/kh-fps.sh 8 "title:"
bash $T/key.sh 20 || exit 3; sleep 2; bash $T/key.sh 19; sleep 2; bash $T/shot.sh "$S-a-title.png" || exit 3
bash $T/key.sh 96 || exit 3; sleep 6; bash $T/shot.sh "$S-b-after-newgame.png" || exit 3
bash $T/key.sh 96; sleep 6; bash $T/shot.sh "$S-c.png" || exit 3
bash $T/key.sh 96; sleep 10; bash $T/shot.sh "$S-d.png" || exit 3; bash $T/kh-fps.sh 8 "after confirm 3:"
sleep 20; bash $T/shot.sh "$S-e-30s.png" || exit 3
bash $T/key.sh 108; sleep 12; bash $T/shot.sh "$S-f-after-start.png" || exit 3; bash $T/kh-fps.sh 8 "after START:"
sleep 30; bash $T/shot.sh "$S-g.png" || exit 3
bash $T/key.sh 96; sleep 15; bash $T/shot.sh "$S-h.png" || exit 3; bash $T/kh-fps.sh 10 "late:"
sleep 30; bash $T/shot.sh "$S-i.png" || exit 3
MSYS_NO_PATHCONV=1 timeout 20 $T/sdk/platform-tools/adb.exe shell "dumpsys thermalservice | grep -m1 'Thermal Status'"
MSYS_NO_PATHCONV=1 timeout 30 $T/sdk/platform-tools/adb.exe shell "f=\$(ls -t /storage/emulated/0/Android/data/com.oasis.kh/files/quick/logs/* | head -1); cat \$f" > $T/logs/kh-phone-$N.log
grep -a -n "no translated\|halted: \|stopped after\|crash\] the\|does not serve\|interpreting\|not in the build" $T/logs/kh-phone-$N.log | cut -c1-230 | head -12
cd $T/tools-java; "/c/Program Files/Eclipse Adoptium/jdk-25.0.5.8-hotspot/bin/java" Sheet.java $S-sheet.png 3 3 $(ls $T/shots/kh-native/$N-[a-i]*.png | sed 's|^/d/|D:/|')
