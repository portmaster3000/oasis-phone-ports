#!/bin/bash
# Builds OUR app (D:\oasis-ps2) at below-normal priority. Log: D:\oasis-tools\android\logs\oasis-N.log (N = first argument).
export JAVA_HOME="D:/oasis-tools/android/jdk17/jdk-17.0.21.1+2"; export ANDROID_HOME="D:/oasis-tools/android/sdk"; export ANDROID_SDK_ROOT="$ANDROID_HOME"
export RUSTUP_HOME="D:/oasis-tools/rust/rustup"; export CARGO_HOME="D:/oasis-tools/rust/cargo"; export GRADLE_USER_HOME="D:/oasis-tools/android/gradle-home"
export PATH="$JAVA_HOME/bin:/d/oasis-tools/rust/cargo/bin:/d/ring-gate-sources/tools/python/tools:$PATH"
L=/d/oasis-tools/android/logs/oasis-${1:-1}.log; cd /d/oasis-ps2
cmd //c "start /b /belownormal /wait gradlew.bat :app:assembleDebug --stacktrace --max-workers=4" > $L 2>&1
grep -h "BUILD \|oasis_bridge.cpp:[0-9]*:[0-9]*: error\|ld.lld: error\|^e: " $L | sed "s/^ *//;s/^C\/C++: //" | sort -u | head -30 | cut -c1-240; find app/build/outputs -name "*.apk" 2>/dev/null
