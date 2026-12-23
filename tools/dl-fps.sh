#!/bin/bash
# MEASURES the Deadlocked app's picture rate on his phone, only while OUR game is in front: Android's own frame statistics for our game
# layer (dumpsys SurfaceFlinger --timestats: cleared, <sec> seconds counted, read). averageFPS = pictures shown per second; the
# present2present line = how many frames came at each gap in ms (16 = an even 60; 25+ = a visible hitch). Sends nothing to the game.
# (--latency gave no rows for this layer on Android 17; the pad recording does not grow per frame: both tried 2026-12-22.)
# Usage: dl-fps.sh [sec, default 10] [label]
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; SEC=${1:-10}
timeout 20 "$A" shell "dumpsys window | grep mCurrentFocus" | grep -q "com.oasis.deadlocked/com.oasis.deadlocked.GameActivity" || { echo "NOT MEASURED: our game is not in front"; exit 3; }
timeout 20 "$A" shell "dumpsys SurfaceFlinger --timestats -clear -enable"; sleep $SEC
timeout 20 "$A" shell "dumpsys SurfaceFlinger --timestats -dump" | tr -d '\r' | awk -v l="$2" '/^layerName = .*SurfaceView\[com.oasis.deadlocked.*BLAST/{on=1} on&&/^totalFrames/{t=$3} on&&/^droppedFrames/{d=$3} on&&/^averageFPS/{f=$3} on&&/^present2present/{getline; h=""; n=split($0,p," "); for(i=1;i<=n;i++){split(p[i],kv,"="); if(kv[2]>0) h=h" "p[i]} print l" "f" pictures per second, "t" frames, "d" dropped; gaps:"h; exit}'
