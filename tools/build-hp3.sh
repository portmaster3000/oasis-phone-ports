#!/bin/bash
# Builds the Azkaban app (D:\oasis-hp3-android): the native library by CMake/ninja, stripped into jniLibs, then the APK by Gradle.
# Log: D:\oasis-tools\android\logs\hp3-app-N.log (N = first argument). The game code and runtime come prebuilt from port-probe-hp3 (game code, generated\hp3c, -ffp-contract=off) and port-probe (runtime).
export JAVA_HOME="D:/oasis-tools/android/jdk17/jdk-17.0.21.1+2"; export ANDROID_HOME="D:/oasis-tools/android/sdk"; export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_USER_HOME="D:/oasis-tools/android/gradle-home"; export PATH="$JAVA_HOME/bin:$PATH"
T=/d/oasis-tools/android; L=$T/logs/hp3-app-${1:-1}.log
"$T/sdk/cmake/3.31.6/bin/ninja.exe" -C D:/oasis-hp3-android/build > $L 2>&1 || { grep -E "error:|undefined symbol" $L | head -20 | cut -c1-240; exit 1; }
"$T/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/windows-x86_64/bin/llvm-strip.exe" -o /d/oasis-hp3-android/app/src/main/jniLibs/arm64-v8a/liboasishp3.so /d/oasis-hp3-android/build/liboasishp3.so
cd /d/oasis-hp3-android; cmd //c "start /b /belownormal /wait gradlew.bat :app:assembleDebug --max-workers=4" >> $L 2>&1
grep -h "BUILD \|^e: \|error:" $L | sort -u | head -20 | cut -c1-240; find app/build/outputs -name "*.apk" 2>/dev/null | xargs -r ls -la | cut -c24-
