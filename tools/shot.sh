#!/bin/bash
# THE ONLY WAY a test may take a picture of the phone: shot.sh <file.png>
# Takes it ONLY while our own app is in front; otherwise nothing is captured (exit 3). Reason: 2026-12-21 23:34 a test
# screenshot caught another app he was using (private). Tests never look at his screen, only at ours.
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
T=$(timeout 20 "$A" shell "dumpsys activity activities | grep topResumedActivity" | tr -d '\r')
case "$T" in *com.oasis.ps2/*|*com.oasis.ffx/*|*com.oasis.deadlocked/*|*com.oasis.azkaban/*|*com.oasis.kh/*|*com.oasis.jak/*|*com.oasis.gow/*|*com.oasis.sly3/*|*com.oasis.sotc/*|*com.oasis.gta3/*|*com.oasis.okami/*|*com.oasis.simpsons/*|*com.oasis.hp5/*) ;; *) echo "NO PICTURE: our app is not in front"; exit 3;; esac
timeout 25 "$A" exec-out screencap -p > "$1"
