#!/bin/bash
# SOUND IS ON in Jak tests (his word 2026-12-22: "turn volume on for testing thiss one i need hear as we test it"). JAK_MUTE="--ez mute true" gives a silent run.
# Jak casual-play test (muted): title -> START -> NEW GAME -> CONTINUE WITHOUT SAVING (a test never fills one of his save slots)
# -> pictures through the opening, then processor use, frame times and battery temperature. Closes the app at the end.
#   bash jak-play.sh <label> "<seconds after starting at which to take pictures>" ["<key>@<second> ..."]
[ -z "$PHONE_LOCK_HELD" ] && . /d/oasis-tools/android/phone-lock.sh; export PHONE_LOCK_HELD=1
export MSYS_NO_PATHCONV=1
T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe; L=$1; S=$T/shots
F=$($A shell "dumpsys window | grep mCurrentFocus"); case "$F" in *com.sec.android.app.launcher*|*null*) ;; *) echo "phone busy: $F"; exit 0;; esac
[ -n "$($A shell 'ps -A | grep oasis')" ] && { echo "our app is running: not testing"; exit 0; }
bash $T/cool.sh 2>&1 | tail -1
echo "battery before: $($A shell "dumpsys battery | grep '^  temperature'" | tr -d '\r')"
$A shell "am start -n com.oasis.jak/.GameActivity $JAK_MUTE" | tail -1
sleep 27; bash $T/jkey.sh 66 || exit 3; sleep 3; bash $T/jkey.sh 62; sleep 2
bash $T/jkey.sh 20 20 20 20; sleep 1; bash $T/shot.sh D:/oasis-tools/android/shots/jak-$L-pick.png | tail -1
bash $T/jkey.sh 62 || exit 3
P=0; i=0
for t in $2; do
  sleep $((t-P)); P=$t
  for k in $3; do [ "${k#*@}" = "$t" ] && bash $T/jkey.sh ${k%@*}; done
  bash $T/shot.sh D:/oasis-tools/android/shots/jak-$L-$i.png | tail -1; i=$((i+1))
done
# frame pacing over the last 8 s: the times Android really showed each picture (SurfaceFlinger's own record for our game surface)
$A shell "dumpsys SurfaceFlinger --list" | tr -d '\r' | grep "com.oasis.jak" | sed -e 's/^RequestedLayerState{[0-9a-f]* //' -e 's/ parentId=.*//' -e 's/}$//' | grep "^SurfaceView" > D:/jak-android/layers-$L.txt
echo "sound players Android has for us: $($A shell "dumpsys audio" 2>/dev/null | tr -d '\r' | grep -c 'AudioPlaybackConfiguration.*u/pid:[0-9]*/'"$($A shell pidof com.oasis.jak:game | tr -d '\r')"'.*state:started')"
$A shell "dumpsys SurfaceFlinger --latency-clear"; sleep 8
: > D:/jak-android/latency-$L.txt
while read LAY; do   # every layer of ours; the one that carries the game's pictures is the one with the most rows
  $A shell "dumpsys SurfaceFlinger --latency '$LAY'" </dev/null | tr -d '\r' > D:/jak-android/lat-tmp.txt
  [ $(wc -l < D:/jak-android/lat-tmp.txt) -gt $(wc -l < D:/jak-android/latency-$L.txt) ] && { cp D:/jak-android/lat-tmp.txt D:/jak-android/latency-$L.txt; echo "pacing layer: $LAY"; }
done < D:/jak-android/layers-$L.txt
/d/ring-gate-sources/tools/python/tools/python.exe -I - D:/jak-android/latency-$L.txt <<'PY'
import sys
t=[int(l.split()[1]) for l in open(sys.argv[1]).read().split('\n')[1:] if len(l.split())==3 and l.split()[1] not in ('0','9223372036854775807')]
t=sorted(set(t)); g=[(b-a)/1e6 for a,b in zip(t,t[1:])]
if g:
    g2=sorted(g); n=len(g)
    print('frame pacing: %d pictures in %.1f s = %.1f per second; gap median %.1f ms, 95%% %.1f ms, worst %.1f ms; gaps over 25 ms: %d'%(n+1,(t[-1]-t[0])/1e9,n/((t[-1]-t[0])/1e9),g2[n//2],g2[int(n*.95)],g2[-1],sum(1 for x in g if x>25)))
else: print('frame pacing: no data for layer')
PY
echo "screen while the game runs: $($A shell "dumpsys display | grep -m1 mActiveRenderFrameRate" | tr -d "\r")"
PID=$($A shell "pidof com.oasis.jak:game" | tr -d '\r')
echo "processor (top, % of one core):"; $A shell "top -b -n 1 -H -p $PID | sed -n '6,14p'" | cut -c1-110
echo "battery after: $($A shell "dumpsys battery | grep '^  temperature'" | tr -d '\r')"
$A shell "dumpsys gfxinfo com.oasis.jak:game | grep -i 'frames rendered\|percentile\|janky'" | head -6
$A shell "run-as com.oasis.jak cat files/log.txt" | tr -d '\r' | sed 's/\x1b\[[0-9;]*m//g' > /d/jak-android/app-$L.log
{ . /d/oasis-tools/android/his-pad.sh; if his_pad; then echo "HE TOOK THE TEST OVER (controller connected): game left running, nothing closed"; else $A shell "am force-stop com.oasis.jak"; fi; }
cd $S; n=0; for f in $(ls jak-$L-[0-9]*.png | sort -t- -k3 -n); do cp $f t$n.png; n=$((n+1)); done
/d/oasis-tools/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe -y -loglevel error -i "t%d.png" -vf "scale=780:360,tile=2x$(( (n+1)/2 ))" jak-$L-sheet.png; rm -f t?.png
