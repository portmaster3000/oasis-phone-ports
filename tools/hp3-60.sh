#!/bin/bash
# OVERNIGHT 2026-12-22: Azkaban's picture rate with and without the 60 fps data word (test switch OASIS_HP3_60), one muted run each from the
# boot to the title (85 s, no presses), phone free and cool before each (thermal 0, asked once a minute, at most 40 min), game closed after.
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; R=$T/logs/hp3-60.txt
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "phone not free: $F" >> $R; exit 0;; esac
env -u MSYS_NO_PATHCONV $A install -r D:/oasis-hp3-android/app/build/outputs/apk/debug/app-debug.apk 2>&1 | tail -1 >> $R
for e in "PS2_EE_LIVE_VERBOSE=1" "PS2_EE_LIVE_VERBOSE=1;OASIS_HP3_60=1"; do
  for i in $(seq 1 40); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
  [ "$t" = "0" ] || { echo "$e: phone did not cool ($t)" >> $R; continue; }
  n=$(echo "$e" | grep -q HP3_60 && echo rate60 || echo rate30)
  HP3ENV="$e" bash $T/hp3-run.sh $n 85 | tail -1 >> $R
  echo "$(date +%H:%M) $n: $(bash $T/hp3-fps.sh 10 title: | head -1) | $($A logcat -d -v brief | grep -a 'rate word' | tail -1 | cut -c1-90)" >> $R
  $A shell "am force-stop com.oasis.azkaban"
done
echo done >> $R
