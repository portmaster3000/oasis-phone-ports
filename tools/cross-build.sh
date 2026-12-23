#!/bin/bash
# Builds, ON THE PC, the libraries of FFX's later-loaded game code for the PHONE's runner (which has no compiler): the PC runner of
# D:\oasis-tools\android\cross-pc in its build-everything-now mode, compiling with the Android NDK. $1 = folder of code images
# (prepare\*.bin), $2 = output folder. The flags below are what the phone runner's compile_flags() gives (live_build.cpp, non-Windows,
# no AVX): they make the PC's stamp equal the phone's (phone log: "[ee-live] stamp ...").
export PS2_EE_LIVE="$2" PS2_EE_LIVE_SAY_STAMP=1 PS2_EE_LIVE_PREPARE="$1" PS2_EE_LIVE_PREPARE_ONLY=1 PS2_VU_LIVE=0 PS2_VOLUME=0
export PS2_VU_CXX=D:/oasis-tools/android/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/windows-x86_64/bin/clang++.exe
export PS2_EE_LIVE_TARGET_FLAGS="-std=c++20 -DNDEBUG -ffp-contract=off -w -fPIC -fvisibility=hidden"
export PS2_EE_LIVE_TARGET_ARGS="--target=aarch64-linux-android29 -static-libstdc++"
cd /d/oasis-tools/android/cross-game && exec /d/oasis-tools/android/cross-pc/ps2run.exe D:/ratchet-sources/ps2-native-recomp/games/ffx/disc/SLUS_203.12 --game-dir D:/oasis-tools/android/cross-game
