#!/bin/bash
# Before a game test on his phone: passes (exit 0) only when the phone is free (home screen in front, no game of ours running) and cool
# (thermal status 0; waits up to 15 minutes for that) AND its fastest core is not capped: on 2026-12-23, after two hours of test runs, the phone
# held cpu7 at 2,438,400 of 4,742,400 kHz with thermal status still 0, and Deadlocked measured 19 pictures a second instead of 45: every
# speed number taken in that state is wrong, and the phone needs rest, not more tests. Exit 3 otherwise, with the reason. Sends nothing to the phone's screen.
export MSYS_NO_PATHCONV=1; A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" 2>/dev/null | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "phone not free: $F" | cut -c1-160; exit 3;; esac
cap() { $A shell "cat /sys/devices/system/cpu/cpu7/cpufreq/scaling_max_freq /sys/devices/system/cpu/cpu7/cpufreq/cpuinfo_max_freq" | tr -d '\r' | tr '\n' ' '; }
for i in $(seq 1 20); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); c=$(cap); set -- $c; [ "$t" = "0" ] && [ "$1" = "$2" ] && exit 0; sleep 45; done; echo "phone did not cool (thermal $t, fastest core at $c kHz)"; exit 3
