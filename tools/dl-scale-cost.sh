#!/bin/bash
# MEASURES what the Drawing size row costs in Deadlocked on his phone (his "deadlock is laggfing now", 2026-12-22): one muted run per size through
# dl-play.sh (his save COPY, station, 10 s of Android's own frame statistics), wide view on, his saved settings untouched (one-run switches).
# Never back to back: before each run it waits until the phone's thermal status is 0 (asked once a minute, at most 40 minutes), and dl-run.sh
# refuses when he has the phone. Each run's game is closed afterwards. Result lines in logs\dl-scale-cost.txt.
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; P=/data/user/0/com.oasis.deadlocked/files
for s in "$@"; do
  for i in $(seq 1 40); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
  [ "$t" = "0" ] || { echo "size $s: phone did not cool (status $t), not run" >> $T/logs/dl-scale-cost.txt; continue; }
  r=$(DLENV="PS2_SCALE=$s;PS2_DL_WIDE=1;PS2_PICTURE_ASPECT=2.1666667;PS2_EE_LIVE=$P/ee-live-fill" bash $T/dl-play.sh scale$s 2>&1 | grep -a "pictures per second\|HE HAS\|RUNNING" | head -1)
  echo "$(date +%H:%M) size ${s}x: $r" >> $T/logs/dl-scale-cost.txt
  $A shell "am force-stop com.oasis.deadlocked"
done
