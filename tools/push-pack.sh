#!/bin/bash
# push-pack.sh <game>   Puts a game's DATA PACK (D:\oasis-tools\android\packs\<game>, made by the engine's toolkit "extract" and slimmed +
# PROVEN by tools-py\pack-slim.py) into the app's folder on the phone as files/pack. Copied under a waiting name first and renamed when
# whole, so a dropped cable never leaves half a pack in use. Only a file copy: nothing is started, and the disc file on the phone is NOT
# touched (it stays until he has played from the pack; removing it is his call).
export MSYS_NO_PATHCONV=1; A=/d/oasis-tools/android/sdk/platform-tools/adb.exe; G=$1; D=/sdcard/Android/data/com.oasis.$G/files
[ -f /d/oasis-tools/android/packs/$G/disc_manifest.tsv ] || { echo "no pack for $G"; exit 2; }
timeout 20 "$A" shell "ps -A -o NAME | grep -c 'com.oasis.$G'" | grep -q "^0" || { echo "$G is running: not touched"; exit 3; }
cd /d/oasis-tools/android/packs || exit 2
timeout 20 "$A" shell "[ -d $D/pack-new ] || mkdir -p $D/pack-new"
timeout 3000 "$A" push $G/. $D/pack-new/ | tail -1
PC=$(find $G -type f | wc -l); PH=$(timeout 30 "$A" shell "find $D/pack-new -type f | wc -l" | tr -d '\r ')
[ "$PC" = "$PH" ] || { echo "COUNT DIFFERS pc $PC phone $PH: left as pack-new"; exit 4; }
timeout 30 "$A" shell "[ -d $D/pack ] && mv $D/pack $D/pack-old; mv $D/pack-new $D/pack && find $D/pack -type d -exec chmod 777 {} + && echo pack in place"
# (folders made over adb belong to "shell" and shut others out: the app did not see its pack, 2026-12-25; so they are opened like the files adb pushes)
