#!/bin/bash
# build-full.sh <game> <N>   A FULL app: the plain app plus the game's data inside it (assets/game.oasisdata = datafiles\<game>.oasisdata.001,
# made by tools-py\datafile.py make), so a phone needs nothing but the APK: DataSetup unpacks it on the first start. For HIS OWN phones and
# his PRIVATE GitHub release only (his word 2026-12-25); the plain build stays the one with nothing of the game in it.
# Only for games whose data is ONE part and whose APK stays under GitHub's 2 GB a file. The data file is MOVED into the app's assets for
# the build and moved back after, so nothing is stored twice and later plain builds are plain again. Result: full\oasis-<game>-full-build<N>.apk
G=$1; N=$2; T=/d/oasis-tools/android; S=/d/oasis-$G-android/app; DF=$T/datafiles/$G.oasisdata.001
[ -f "$DF" ] || { echo "no $DF (datafile.py make $G first)"; exit 1; }
[ -f "$T/datafiles/$G.oasisdata.002" ] && { echo "$G's data is more than one part: too big for one full app"; exit 1; }
grep -q noCompress $S/build.gradle.kts 2>/dev/null || sed -i 's/^    buildTypes {/    androidResources { noCompress += listOf("oasisdata") }   \/\/ a full build'"'"'s game data is stored as it is\n    buildTypes {/' $S/build.gradle.kts
mkdir -p $S/src/main/assets $T/full; mv "$DF" $S/src/main/assets/game.oasisdata
bash $T/build-app.sh $G $N 2>&1 | grep "BUILD\|^e: \|error:" | head -5
mv $S/src/main/assets/game.oasisdata "$DF"
cp $S/build/outputs/apk/debug/app-debug.apk $T/full/oasis-$G-full-build$N.apk; ls -la $T/full/oasis-$G-full-build$N.apk | awk '{printf "%s %d MB\n",$9,$5/1048576}'
