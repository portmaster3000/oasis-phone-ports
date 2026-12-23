#!/bin/bash
# From FFX's title (cursor on NEW GAME) on the TEST COPY: start a new game, tap Cross through the opening and, every round,
# tap D-pad up 6 times, reading the field-position candidate 0x562818 before and after the taps through the hero link.
# If it is Tidus, it changes only across the taps while he can walk. Read only; muted; presses only through key.sh.
P=/d/ring-gate-sources/tools/python/tools/python.exe
L="C:/Users/dusti/Documents/minecraft mods code by ai/projects/ps2-android/tools/oasis_link.py"
K=/d/oasis-tools/android/key.sh; S=/d/oasis-tools/android/shots/hero-probe; O=/d/oasis-tools/android/logs/hero-probe2.txt; : > $O
rd() { "$P" "$L" read 562818 3 2>&1 | tail -1; }

for i in $(seq 1 70); do
  bash $K 96 || { echo "STOPPED: he has the phone" >> $O; exit 3; }
  a=$(rd); bash $K 19 19 19 19 19 19 || { echo "STOPPED: he has the phone" >> $O; exit 3; }; b=$(rd)
  echo "i=$i before $a after $b room $("$P" "$L" read 3162E0 1 2>&1 | tail -1)" >> $O
  [ $((i % 10)) -eq 0 ] && bash /d/oasis-tools/android/shot.sh $S/p$i.png
  sleep 3
done
echo DONE >> $O
