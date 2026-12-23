#!/bin/bash
# heatab.sh <label> "<am extras>": ONE Azkaban corridor run with heat readings (2026-12-23). Thread processor time over 10 s in the
# corridor, the cores' current speeds sampled 5 times, battery temperature before and after, picture rate from walk.sh. cool.sh first.
cd /d/oasis-tools/android; export MSYS_NO_PATHCONV=1; A=sdk/platform-tools/adb.exe; L=$1; X=$2
bash cool.sh > /dev/null || { echo "$L: phone not free/cool"; exit 1; }
T0=$($A shell dumpsys battery | tr -d "\r" | grep -m1 "^  temperature" | tr -dc 0-9)
(bash walk.sh com.oasis.azkaban $L "$X" hp3-fps.sh 86:96 96:96 106:96 118:96 134:22 158 > logs/$L.txt 2>&1 &); sleep 140
$A shell 'P=$(pidof com.oasis.azkaban:game); s() { for t in /proc/$P/task/*; do echo "$(cat $t/comm | tr " " _) $(cut -d")" -f2 $t/stat | cut -d" " -f13,14)"; done; }; s > /data/local/tmp/h1; F=""; for i in 1 2 3 4 5; do F="$F $(cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq | tr "\n" ",")"; sleep 2; done; s > /data/local/tmp/h2; T=0; paste -d" " /data/local/tmp/h1 /data/local/tmp/h2 | while read n u1 s1 n2 u2 s2; do d=$((u2+s2-u1-s1)); [ $d -gt 20 ] && echo "$n ${d}0ms"; done | sort -t" " -k2 -n -r | head -6 | tr "\n" " "; echo; for f in $F; do echo "freq $f"; done; rm /data/local/tmp/h1 /data/local/tmp/h2' | tr -d '\r' > logs/$L-heat.txt
sleep 30
T1=$($A shell dumpsys battery | tr -d "\r" | grep -m1 "^  temperature" | tr -dc 0-9)
echo "== $L  battery $T0 -> $T1 (tenths C)"; head -1 logs/$L-heat.txt; grep freq logs/$L-heat.txt | head -5
$A logcat -d -s OASiSHP3 2>/dev/null | grep -i "perf hint" | tail -1 | cut -c1-140; head -1 logs/$L.txt | cut -c1-150
