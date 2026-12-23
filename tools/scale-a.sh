#!/bin/bash
T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe
F=$(MSYS_NO_PATHCONV=1 $A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "install: phone not free" >> $T/logs/one-run.txt; exit 0;; esac
for a in ffx kh hp3; do $A install -r D:/oasis-$a-android/app/build/outputs/apk/debug/app-debug.apk 2>&1 | tail -1 >> $T/logs/one-run.txt; done
bash $T/one-run.sh com.oasis.ffx ffx-fps.sh ffx-1x-full "--ez testfull true"
bash $T/one-run.sh com.oasis.ffx ffx-fps.sh ffx-2x-full "--ez testfull true --es env PS2_SCALE=2"
bash $T/one-run.sh com.oasis.kh kh-fps.sh kh-1x-full "--ez testfull true"
echo a-done >> $T/logs/one-run.txt
