#!/bin/bash
# real-stills.sh <game> <p> <sel> [<p> <sel> ...]  -> D:\oasis-tools\android\shots\<game>-real-<p><sel>.png from mockups\<game>-launcher-real.html
E="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"; G=$1; shift
U="file:///C:/Users/dusti/Documents/minecraft%20mods%20code%20by%20ai/projects/ps2-android/mockups/$G-launcher-real.html"
while [ -n "$1" ]; do
  "$E" --headless=new --disable-gpu --hide-scrollbars --user-data-dir=D:/oasis-tools/edge-headless-profile --window-size=2340,1080 --virtual-time-budget=3000 --screenshot="D:/oasis-tools/android/shots/$G-real-$1$2.png" "$U?p=$1&sel=$2" >/dev/null 2>&1
  shift 2
done
