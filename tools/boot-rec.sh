#!/bin/bash
# RECORDS A GAME'S REAL BOOT ON HIS PHONE for its launcher's animated boot screens (his word 2026-12-23: "none of pre launcher boot stuff is
# animated that should be"): one MUTED run of OUR game from a cold start, the phone's own screen recorder running for <sec> seconds, game closed
# after. Only when the phone is free (home screen, no game of ours running) and cool (thermal 0). Sends no presses. The recording is his game
# drawn from his disc: it stays on the phone/PC work folder and in the app's own folder, never in an APK.
# E="A=1;B=2" adds one-run switches. The run carries a white flash (syncmark) and writes the sound it would play (OASIS_AUDIO_REC).
# Usage: boot-rec.sh <pkg> <name> <sec> "<am extras>"      -> D:\oasis-tools\android\boot\<name>-raw.mp4, logcat lines in boot\<name>-log.txt
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; P=$1; N=$2; S=$3; X=$4; mkdir -p $T/boot
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus; ps -A -o NAME | grep -c ':game'" 2>/dev/null | tr -d '\r'); case "$F" in *sec.android.app.launcher*0) ;; *) echo "$N: phone not free: $F"; exit 3;; esac
for i in $(seq 1 30); do t=$($A shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -dc 0-9); [ "$t" = "0" ] && break; sleep 60; done
[ "$t" = "0" ] || { echo "$N: phone did not cool ($t)"; exit 3; }
R=/sdcard/Android/data/$P/files/boot-raw.mp4
$A logcat -c
$A shell "screenrecord --time-limit $S --bit-rate 12000000 $R" & RP=$!
sleep 2
AR=/sdcard/Android/data/$P/files/boot-audio.raw; $A shell "rm -f $AR"
$A shell "am start -n $P/.GameActivity --ez mute true --ez syncmark true --es env \"OASIS_AUDIO_REC=$AR${E:+;$E}\" $X" > /dev/null
wait $RP
F=$($A shell "dumpsys window | grep -m1 mCurrentFocus" | tr -d '\r'); echo "$F" | grep -q "$P" || echo "$N: WARNING our game was not in front at the end: $F"
$A shell "am force-stop $P"
$A logcat -d -v epoch | grep -a "OASiS\|audio rec" | cut -c1-200 > $T/boot/$N-log.txt
$A pull $R D:/oasis-tools/android/boot/$N-raw.mp4 2>&1 | tail -1 | cut -c1-120
[ -s $T/boot/$N-raw.mp4 ] && $A shell "rm $R"   # removed from the phone only once it is here (the first run lost one: path was rewritten by Git Bash)
$A pull $AR D:/oasis-tools/android/boot/$N-audio.raw 2>&1 | tail -1 | cut -c1-120
[ -s $T/boot/$N-audio.raw ] && $A shell "rm $AR"
