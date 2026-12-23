#!/bin/bash
# TEST: Deadlocked on his phone, muted, from the title into his save COPY: START, SINGLE PLAYER, LOAD, the save, the difficulty, then the level (45 s).
# DLENV="NAME=VALUE;..." sets runtime switches for the run. Pictures to shots\dl-native\<name>-*.png, picture rate by dl-fps.sh, then the stops from the phone's own log.
# Every press goes through key.sh (refuses when he has the phone). Usage: dl-play.sh <name>
T=/d/oasis-tools/android; N=$1; S="D:/oasis-tools/android/shots/dl-native/$N"
set -o pipefail; bash $T/dl-run.sh $N 55 | tail -1 || exit 3   # pipefail: without it a refused start still sent the presses (2026-12-22)
bash $T/key.sh 108 || exit 3; sleep 7; bash $T/key.sh 96; sleep 7; bash $T/key.sh 96; sleep 8; bash $T/shot.sh "$S-saves.png" || exit 3
bash $T/key.sh 96; sleep 9; bash $T/shot.sh "$S-difficulty.png" || exit 3
bash $T/key.sh 96; sleep 45; bash $T/shot.sh "$S-level.png" || exit 3; bash $T/dl-fps.sh 10 "in the level, standing:"
MSYS_NO_PATHCONV=1 timeout 30 $T/sdk/platform-tools/adb.exe shell "run-as com.oasis.deadlocked sh -c 'f=\$(ls -t /storage/emulated/0/Android/data/com.oasis.deadlocked/files/quick/logs/* | head -1); cat \$f'" > $T/logs/dl-phone-$N.log
grep -a -n "no translated\|halted: \|stopped after\|crash\] the\|does not serve" $T/logs/dl-phone-$N.log | cut -c1-230 | head -8
