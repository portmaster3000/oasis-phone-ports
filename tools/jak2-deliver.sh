#!/bin/bash
# Waits (read-only checks, up to ~8 min) until the phone is on its home screen with none of our apps running and stays so for 20 s;
# then copies Jak II game files newer than jak2-logs/marker into the app, installs the current app build, and replays Jak II's opening
# with pictures (label $1). If he is still using the phone it prints "still in use" and does nothing.
[ -z "$PHONE_LOCK_HELD" ] && . /d/oasis-tools/android/phone-lock.sh; export PHONE_LOCK_HELD=1
export MSYS_NO_PATHCONV=1; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe
free() { F=$($A shell "dumpsys window | grep mCurrentFocus"); case "$F" in *com.sec.android.app.launcher*) [ -z "$($A shell 'ps -A | grep oasis')" ];; *) false;; esac; }
OK=""; for i in $(seq 1 24); do if free; then sleep 20; free && { OK=1; break; }; fi; sleep 20; done
[ -z "$OK" ] && { echo "still in use: $F" | cut -c1-110; exit 2; }
cd /d/jak-android/data/out/jak2; N=$(find iso -newer /d/jak-android/jak2-logs/marker -type f | wc -l)
if [ "$N" -gt 0 ] && [ ! -f /d/jak-android/jak2-logs/pushed-$(stat -c %Y /d/jak-android/jak2-logs/marker) ]; then
  $A shell "rm -rf /data/local/tmp/jak2up; mkdir -p /data/local/tmp/jak2up/iso"
  find iso -newer /d/jak-android/jak2-logs/marker -type f | while read f; do $A push "$f" /data/local/tmp/jak2up/$f >/dev/null </dev/null || echo "FAIL $f"; done
  $A shell "ls /data/local/tmp/jak2up/iso | wc -l; cd /data/local/tmp/jak2up && tar cf - iso | run-as com.oasis.jak tar xf - -C files/data/out/jak2 && echo copied; rm -rf /data/local/tmp/jak2up" | tr '\n' ' '
  touch /d/jak-android/jak2-logs/pushed-$(stat -c %Y /d/jak-android/jak2-logs/marker)
fi
free || { echo "he came back: stopping"; exit 2; }
$A install -r D:/oasis-jak-android/app/build/outputs/apk/debug/app-debug.apk | tail -1
bash $T/jak-steps.sh $1 jak2 150 "8:- 30:- 54:66 60:62 66:20,20,20,20 72:62 95:- 118:- 142:-" 2>&1 | tail -3 | cut -c1-150
