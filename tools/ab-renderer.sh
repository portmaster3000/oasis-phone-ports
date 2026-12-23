#!/bin/bash
# A/B of the two graphics modes on his phone, back to back (A,B,A,B: his rule for speed compares).
# Same game, same 45 s from boot, muted, settings for that run only. Reads our own STATS lines (one every 2 s).
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
G=/storage/emulated/0/Android/data/com.oasis.ps2/files/test-games/ffx-TEST-COPY.iso
for run in 12 14 12 14; do
  "$A" shell am force-stop com.oasis.ps2; sleep 2; "$A" logcat -c
  "$A" shell "am start -n com.oasis.ps2/.GameActivity --ez test true --ez mute true --es game $G --es set 'EmuCore/GS|Renderer|$run'" >/dev/null
  sleep 50
  name=$([ $run = 12 ] && echo OPENGL || echo VULKAN)
  "$A" logcat -d -s OASiS:V | grep STATS | tail -n +4 | sed 's/.*frame_ms=\([0-9.]*\) worst_ms=\([0-9.]*\).*/\1 \2/' | awk -v n=$name '{c++; m+=$1; if($2>w)w=$2; if($2>25)b++} END{printf "%s samples=%d mean_ms=%.2f worst_ms=%.1f samples_with_a_frame_over_25ms=%d\n", n,c,m/c,w,b}'
  "$A" logcat -d | grep -i -m1 -E "Using (Vulkan|OpenGL)|Renderer: |GS: .*(Vulkan|OpenGL)" | cut -c32-150
  "$A" shell "dumpsys thermalservice | grep -m1 'Thermal Status'" | tr -d '\r'
done
"$A" shell am force-stop com.oasis.ps2; sleep 1; "$A" shell am start -n com.oasis.ps2/.LibraryActivity >/dev/null
