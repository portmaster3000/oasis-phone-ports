#!/bin/bash
# SOUND IS ON in Jak tests (his word 2026-12-22: "turn volume on for testing thiss one i need hear as we test it"). JAK_MUTE="--ez mute true" gives a silent run.
# One muted test start of the Jak app: checks the phone is free, cools, installs if asked, starts, waits, picture(s), log, closes.
#   bash jak-run.sh <label> <seconds> [install]
[ -z "$PHONE_LOCK_HELD" ] && . /d/oasis-tools/android/phone-lock.sh; export PHONE_LOCK_HELD=1
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; L=$1; S=${2:-25}
F=$($A shell "dumpsys window | grep mCurrentFocus"); case "$F" in *com.sec.android.app.launcher*|*null*) ;; *) echo "phone busy: $F"; exit 2;; esac
[ -n "$($A shell 'ps -A | grep oasis')" ] && { echo "one of our apps is running: not testing"; exit 2; }
bash $T/cool.sh 2>&1 | tail -1
[ "$3" = install ] && $A install -r D:/oasis-jak-android/app/build/outputs/apk/debug/app-debug.apk 2>&1 | tail -1
$A logcat -c; $A shell "am start -n com.oasis.jak/.GameActivity $JAK_MUTE $JAK_EXTRAS" | tail -1
# JAK_SHOTS="6 12 20": extra pictures at those seconds (jak-<label>-<second>.png), then the last one at <seconds>
P=0; for t in $JAK_SHOTS; do sleep $((t-P)); P=$t; bash $T/shot.sh D:/oasis-tools/android/shots/jak-$L-$t.png 2>&1 | tail -1; done
sleep $((S-P)); bash $T/shot.sh D:/oasis-tools/android/shots/jak-$L.png 2>&1 | tail -1
$A shell "run-as com.oasis.jak cat files/log.txt" | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g' > /d/jak-android/app-$L.log
$A logcat -d | grep -E "Fatal signal|OASiSJak|AndroidRuntime" | tail -12 | cut -c1-220
$A logcat -d -b crash | grep "#0[0-9]" | tail -8 | sed 's/.*pc \([0-9a-f]*\) .*\/\(lib[a-zA-Z0-9_+]*\.so\).*/\1 \2/' > /d/jak-android/bt-$L.txt
{ . /d/oasis-tools/android/his-pad.sh; if his_pad; then echo "HE TOOK THE TEST OVER (controller connected): game left running, nothing closed"; else $A shell "am force-stop com.oasis.jak"; fi; }
R=$T/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/windows-x86_64/bin
while read a lib; do case "$lib" in libmain.so) $R/llvm-addr2line.exe -f -C -e D:/jak-android/build/game/libmain.so 0x$a | tr '\n' ' ' | sed 's#D:/jak-android/src/##' | cut -c1-170; echo;; *) echo "$a $lib";; esac; done < /d/jak-android/bt-$L.txt
wc -l < /d/jak-android/app-$L.log
