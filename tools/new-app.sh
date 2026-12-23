#!/usr/bin/env bash
# new-app.sh <name> "<Label>" <icon.png>   Makes D:\oasis-<name>-android (package com.oasis.<name>, library liboasis<name>.so, game code
# port-probe-<name>\libps2game.a) from the Azkaban app, the plainest of ours (no code loaded from the disc). What is changed besides the
# names: Azkaban's own memory code (hp3_rate / hp3_wide: they WRITE at Azkaban's addresses) is not called, and the Picture shape row is
# locked at 4:3 until this game's own wide picture is found and proven. Then configures the native build. Build: build-app.sh <name> N.
set -e; n=$1; L=$2; I=$3; S=/d/oasis-hp3-android; D=/d/oasis-$n-android; T=D:/oasis-tools/android
[ -e $D ] && { echo "$D exists"; exit 1; }
mkdir -p $D; (cd $S; tar cf - --exclude=./build --exclude=./app/build --exclude=./.gradle --exclude=./icon --exclude=jniLibs .) | (cd $D; tar xf -)
mv $D/app/src/main/java/com/oasis/azkaban $D/app/src/main/java/com/oasis/$n; mkdir -p $D/app/src/main/jniLibs/arm64-v8a $D/icon
U=$(echo $n | tr a-z A-Z)
find $D -type f \( -name "*.kt" -o -name "*.cpp" -o -name "*.kts" -o -name "*.xml" -o -name "CMakeLists.txt" \) -print0 | xargs -0 sed -i \
  -e "s/com\.oasis\.azkaban/com.oasis.$n/g" -e "s/com_oasis_azkaban/com_oasis_$n/g" -e "s/oasishp3/oasis$n/g" -e "s/port-probe-hp3/port-probe-$n/g" \
  -e "s/android:label=\"Azkaban\"/android:label=\"$L\"/" -e "s/azkaban\.iso/$n.iso/g" -e "s/azkaban-card/$n-card/g" \
  -e "s/getSharedPreferences(\"azkaban\"/getSharedPreferences(\"$n\"/" -e "s/OasisAzkaban/Oasis$U/" -e "s/\"OASiSHP3\"/\"OASiS$U\"/g" -e "s/\"hp3-port\"/\"$n-port\"/"
sed -i -e 's|        hp3_rate(); hp3_wide();|        // (Azkaban only: hp3_rate / hp3_wide write at that game'"'"'s addresses; never called in this app)|' \
  -e 's|    if (const char \*w = std::getenv("OASIS_HP3_WIDE")).*|    // (Azkaban only: OASIS_HP3_WIDE is not read in this app)|' $D/native/android_window.cpp
sed -i -e 's|if (get(c, "shape") == 0) {|if (false) {   /* locked at 4:3: this game'"'"'s own wide picture is not found yet */|' \
  -e 's|listOf("FULL SCREEN", "4:3"), 0, restart = true)|listOf("4:3"), 0, restart = true, later = "LOCKED")|' $D/app/src/main/java/com/oasis/$n/Settings.kt
K=$D/app/src/main/java/com/oasis/$n/LauncherActivity.kt   # launcher: pictures by NAME (frame_<name>.jpg), a fourth sound "end", own texts
sed -i -e 's/n.filter { it.isDigit() }/n.filter { it.isLetterOrDigit() }/' -e 's/listOf("move", "ok", "back")/listOf("move", "ok", "back", "end")/' -e "s/put your own Azkaban .iso/put your own $L .iso/" -e 's/build 34/build 1/' $K
grep -c "never called in this app\|is not read in this app" $D/native/android_window.cpp; grep -c 'if (false)\|listOf("4:3")' $D/app/src/main/java/com/oasis/$n/Settings.kt
cp "$I" $D/icon/$n-icon.png; for r in $D/app/src/main/res/mipmap-*; do cp "$I" $r/ic_launcher.png; done
C=$T/sdk/cmake/3.31.6/bin
"$C/cmake.exe" -S D:/oasis-$n-android/native -B D:/oasis-$n-android/build -G Ninja -DCMAKE_MAKE_PROGRAM=$C/ninja.exe -DCMAKE_TOOLCHAIN_FILE=$T/sdk/ndk/29.0.14206865/build/cmake/android.toolchain.cmake \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-29 -DCMAKE_BUILD_TYPE=Release > $T/logs/$n-app-config.log 2>&1 && echo configured || tail -5 $T/logs/$n-app-config.log
