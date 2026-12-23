#!/bin/bash
# Jak tests' buttons: KEYBOARD keys into the Jak game screen (the engine's own keyboard map, input_bindings.cpp: ENTER 66 = START,
# SPACE 62 = X, E 33 = circle, F 34 = square, R 46 = triangle, arrows 19/20/21/22 = D-pad, W 51 A 29 S 47 D 32 = left stick).
# Same rule as key.sh: presses ONLY while com.oasis.jak's game screen is in front; otherwise nothing and exit 3.
#   bash jkey.sh <keycode> [keycode...]      HOLD=<ms> to hold longer (default 120)
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
T=$(timeout 20 "$A" shell "dumpsys activity activities | grep topResumedActivity" | tr -d '\r')
case "$T" in *com.oasis.jak/.GameActivity*) ;; *) echo "NO PRESS: the Jak game screen is not in front"; exit 3;; esac
. /d/oasis-tools/android/his-pad.sh; if his_pad; then echo "NO PRESS: a controller is connected to the game (he may be playing)"; exit 5; fi
for k in "$@"; do timeout 10 "$A" shell input keyboard keyevent --duration ${HOLD:-120} $k; done
