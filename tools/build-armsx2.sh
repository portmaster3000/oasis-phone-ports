#!/bin/bash
# First build of ARMSX2 unchanged (2026-12-22). Recipe: its .github/workflows/build-all.yml, the Android job.
export JAVA_HOME="D:/oasis-tools/android/jdk17/jdk-17.0.21.1+2"
export ANDROID_HOME="D:/oasis-tools/android/sdk" ANDROID_SDK_ROOT="D:/oasis-tools/android/sdk"
export RUSTUP_HOME="D:/oasis-tools/rust/rustup" CARGO_HOME="D:/oasis-tools/rust/cargo"
export GRADLE_USER_HOME="D:/oasis-tools/android/gradle-home"
export PATH="$JAVA_HOME/bin:/d/oasis-tools/rust/cargo/bin:/d/ring-gate-sources/tools/python/tools:$PATH"
cd /d/ps2-android-sources/ARMSX2/platforms/android || exit 1
L=/d/oasis-tools/android/logs
if [ ! -d app/src/main/cpp/3rdparty/shaderc/third_party/glslang ]; then python app/src/main/cpp/3rdparty/shaderc/utils/git-sync-deps > $L/sync.log 2>&1; echo "sync exit $?"; fi
ls app/src/main/cpp/3rdparty/shaderc/third_party | tr '\n' ' '; echo
cmd //c "start /b /belownormal /wait gradlew.bat :app:assembleGithubDebug "-Parmsx2.appLabel=OASiS PS2" --stacktrace --max-workers=4" > $L/build-3.log 2>&1; echo "gradle exit $?"
grep -n "BUILD \|FAILED\|error:\|What went wrong" -A3 $L/build-3.log | head -40 | cut -c1-260
find app/build/outputs -name "*.apk" 2>/dev/null | head
