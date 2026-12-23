#!/bin/bash
# OVERNIGHT 2026-12-22: the game's OWN scene skip on his phone (KH app build 9, switch OASIS_KH_SKIP for this run only; his settings untouched).
# Muted, from the boot: title, NEW GAME and its questions (A), the opening film plays in full (the game cannot pause a film), then the app's own
# log line "a scene that can be paused began" is waited for (asked every 3 s, at most 8 min): START (pause), picture, TRIANGLE (skip), pictures,
# picture rate. Every press through key.sh, every picture through shot.sh (both refuse when our game is not in front). Game closed after.
# Waits for the other queued phone runs first; phone free and cool (thermal 0) before it starts.
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; R=$T/logs/kh-skip2.txt; S=D:/oasis-tools/android/shots/kh-native/skip2
while ps -ef | grep -v grep | grep -q "hp3-60.sh\|wide-night\|dl-lag-2x\|dl-scale-cost"; do sleep 20; done
for i in $(seq 1 40); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "phone did not cool ($t): not run" > $R; exit 0; }
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "phone not free: $F" > $R; exit 0;; esac
env -u MSYS_NO_PATHCONV $A install -r D:/oasis-kh-android/app/build/outputs/apk/debug/app-debug.apk 2>&1 | tail -1 > $R
$A logcat -c; $A shell "am force-stop com.oasis.kh; am start -n com.oasis.kh/.GameActivity --ez mute true --es env 'OASIS_KH_SKIP=1'" > /dev/null
sleep 32; bash $T/key.sh 20 || { echo "not in front at the title" >> $R; exit 0; }; sleep 2; bash $T/key.sh 19; sleep 2
for i in 1 2 3 4 5; do bash $T/key.sh 96 || exit 0; sleep 6; done
ok=0; for i in $(seq 1 160); do $A logcat -d -v brief | grep -a -q "scene that can be paused began" && { ok=1; break; }; sleep 3; done
echo "$(date +%H:%M) pausable scene seen: $ok after about $((i*3)) s" >> $R
if [ $ok = 1 ]; then
  sleep 4; bash $T/key.sh 108; sleep 3; bash $T/shot.sh $S-1-paused.png; t0=$(date +%s)
  bash $T/key.sh 100; sleep 4; bash $T/shot.sh $S-2-after-triangle.png; sleep 8; bash $T/shot.sh $S-3-12s-later.png
  echo "rate: $(bash $T/kh-fps.sh 8 after-skip: | head -1)" >> $R; bash $T/shot.sh $S-4-end.png
fi
$A logcat -d -v brief | grep -a "scene skip" | cut -c1-120 >> $R
$A shell "am force-stop com.oasis.kh; dumpsys thermalservice | grep -m1 'Thermal Status'" >> $R
echo done >> $R
