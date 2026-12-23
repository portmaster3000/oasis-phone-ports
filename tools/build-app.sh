#!/bin/bash
# build-app.sh <name> <N>: builds D:\oasis-<name>-android (made by new-app.sh): native library by ninja, stripped into jniLibs, APK by Gradle. Log: logs\<name>-app-N.log
export JAVA_HOME="D:/oasis-tools/android/jdk17/jdk-17.0.21.1+2"; export ANDROID_HOME="D:/oasis-tools/android/sdk"; export ANDROID_SDK_ROOT="$ANDROID_HOME"
export GRADLE_USER_HOME="D:/oasis-tools/android/gradle-home"; export PATH="$JAVA_HOME/bin:$PATH"
G=$1; T=/d/oasis-tools/android; L=$T/logs/${G}-app-${2:-1}.log
"$T/sdk/cmake/3.31.6/bin/ninja.exe" -C D:/oasis-${G}-android/build > $L 2>&1 || { grep -E "error:|undefined symbol" $L | head -20 | cut -c1-240; exit 1; }
"$T/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/windows-x86_64/bin/llvm-strip.exe" -o /d/oasis-${G}-android/app/src/main/jniLibs/arm64-v8a/liboasis${G}.so /d/oasis-${G}-android/build/liboasis${G}.so
cd /d/oasis-${G}-android; cmd //c "start /b /belownormal /wait gradlew.bat :app:assembleDebug --max-workers=4" >> $L 2>&1
grep -h "BUILD \|^e: \|error:" $L | sort -u | head -20 | cut -c1-240; find app/build/outputs -name "*.apk" 2>/dev/null | xargs -r ls -la | cut -c24-
