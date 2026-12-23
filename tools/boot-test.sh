#!/bin/bash
# boot-test.sh <game> <record s> <hidden-boot wait s>   One game's boot work on his phone, start to end (2026-12-25):
#   1 installs the newest build (push-launcher.sh: only from the home screen)
#   2 records its PLAIN boot (logos and all, muted, no presses) for the launcher's boot film   -> boot\<game>-raw.mp4 + sheet
#   3 starts it with the hidden boot (no presses), pictures it after <wait> s                   -> shots\<game>\hb-1.png
#   4 starts it again (should load the title state), pictures it at 5 s                         -> shots\<game>\ts-1.png
# The phone is rested before every start (cool.sh); every start is closed again; his card's fingerprint is printed before and after.
G=$1; REC=$2; WAIT=$3; T=/d/oasis-tools/android; A=$T/sdk/platform-tools/adb.exe
F=D:/oasis-tools/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe
card() { MSYS_NO_PATHCONV=1 timeout 20 $A shell "md5sum /sdcard/Android/data/com.oasis.$G/files/$G-card.ps2" | cut -c1-32; }
echo "card before: $(card)"
bash $T/push-launcher.sh $G | tail -1 | cut -c1-30
bash $T/cool.sh | tail -1
bash $T/boot-rec.sh com.oasis.$G $G $REC "--ez plainboot true" 2>&1 | tail -1 | cut -c1-90
$F -y -loglevel error -i D:/oasis-tools/android/boot/$G-raw.mp4 -vf "fps=1,scale=390:-1,drawtext=fontfile='C\:/Windows/Fonts/arial.ttf':text='%{eif\:t\:d}':fontcolor=yellow:fontsize=26:x=4:y=4:box=1:boxcolor=black,tile=8x6" -frames:v 1 D:/oasis-tools/android/boot/$G-sheet.png
bash $T/cool.sh | tail -1
HOLD=400 bash $T/app-play.sh $G hb w$WAIT shot 2>&1 | grep "closed\|HE HAS\|another" | cut -c1-100
MSYS_NO_PATHCONV=1 timeout 20 $A shell "ls -la /sdcard/Android/data/com.oasis.$G/files/launcher/ | grep title" | cut -c30-110
bash $T/cool.sh | tail -1
HOLD=400 bash $T/app-play.sh $G ts w5 shot w5 fps shot 2>&1 | grep "pictures\|closed\|HE HAS\|another" | cut -c1-120
MSYS_NO_PATHCONV=1 timeout 10 $A logcat -d -t 9000 2>/dev/null | grep "OASiS.*start: \|hidden boot: " | tail -4 | cut -c32-130
echo "card after:  $(card)"
(cd $T/shots/$G && $F -y -loglevel error -i hb-1.png -i ts-1.png -i ts-2.png -filter_complex "[0][1][2]hstack=3,scale=2340:-1" boot-sheet.png)
