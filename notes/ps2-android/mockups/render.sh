#!/usr/bin/env bash
# render.sh <game> "<query>:<name>" ...   stills of <game>-prelauncher-mock-v1.html with Edge headless, then a 2x2 sheet of the first four
g=$1; shift; E="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"; U="file:///C:/Users/dusti/Documents/minecraft%20mods%20code%20by%20ai/projects/ps2-android/mockups/$g-prelauncher-mock-v1.html"; W=$(cygpath -w "$PWD"); L=()
for q in "$@"; do "$E" --headless=new --disable-gpu --hide-scrollbars --user-data-dir="D:\\oasis-tools\\edge-headless-profile" --window-size=2340,1080 --virtual-time-budget=3000 --screenshot="$W\\$g-mock-v1-${q##*:}.png" "$U?${q%%:*}" > /dev/null 2>&1; L+=("$g-mock-v1-${q##*:}.png"); done
D:/oasis-tools/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe -y -loglevel error -i "${L[0]}" -i "${L[1]}" -i "${L[2]}" -i "${L[3]}" -filter_complex "[0]scale=1170:540[b];[1]scale=1170:540[c];[2]scale=1170:540[d];[3]scale=1170:540[e];[b][c][d][e]xstack=inputs=4:layout=0_0|w0_0|0_h0|w0_h0" $g-mock-v1-SHEET.png
