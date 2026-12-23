#!/bin/bash
# Copies the phone's game-code libraries (built on the PC by cross-build-dl.sh into cross-out-dl as <stamp>-<id>.dll) into the Deadlocked app's
# INTERNAL folder files/ee-live as .so, only those not sent before. Stops our app first (a running game holds its libraries).
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; O=/d/oasis-tools/android/cross-out-dl; W=/d/oasis-tools/android/cross-send-dl
mkdir -p $W/sent $W/go; rm -f $W/go/*
n=0; for f in $O/01f32636-*.dll; do b=$(basename "$f" .dll); [ -e "$W/sent/$b" ] && continue; cp "$f" "$W/go/$b.so"; n=$((n+1)); done
echo "to send: $n"; [ $n -eq 0 ] && exit 0
( cd $W/go && tar -cf ../go.tar . )
timeout 20 "$A" shell "am force-stop com.oasis.deadlocked; run-as com.oasis.deadlocked mkdir -p files/ee-live"
timeout 900 "$A" push "$(cygpath -w $W/go.tar)" /data/local/tmp/ee-live.tar | tail -1 | cut -c1-100
timeout 600 "$A" shell "cat /data/local/tmp/ee-live.tar | run-as com.oasis.deadlocked sh -c 'cd files/ee-live && tar -xf - && ls | wc -l && du -sh . | cut -f1'; rm /data/local/tmp/ee-live.tar"
for f in $W/go/*.so; do touch "$W/sent/$(basename "$f" .so)"; done; rm -f $W/go/* $W/go.tar
