#!/bin/bash
# KH (2026-12-22): prepare-kh = copies of games\kh\prepare (8 images of the code the game loads at 0x00F20000); cross-game-kh = the PC entries.txt; KH has no ee-live hooks.txt (its hooks are in the built-in code, aot-hooks.txt). Lines below about Deadlocked files describe the script this was made from.
# KINGDOM HEARTS's later-loaded game code as libraries for the PHONE's runner, built ON THE PC (the phone has no compiler). Same way as
# cross-build.sh (FFX): the PC runner of cross-pc in its build-everything-now mode with the Android NDK's compiler. The runner's own
# game does not matter here (ee_live.cpp 1492: "Game-neutral: any game's prepare folder works"); what the libraries are made FOR is in
# the stamp: the translator, the headers, these flags, Deadlocked's program file (disc\SCUS_974.65) and its hooks.txt (cross-game-kh
# holds the same hooks.txt that goes to the phone). The phone prints its stamp at start ("[ee-live] stamp ..."): the two must be equal.
# IMAGES: prepare-kh = his 17 prepared images (copies of games\deadlocked\prepare) + 00800000_loader, made by us from the boot program
# on his disc (SCUS_974.65 is one segment loaded at 0x800000, entry 0x800008; the PC translates it while running, the phone cannot).
# cross-game-kh also holds the PC's entries.txt (function entries the PC learned), which the translator reads for every image.
# Below-normal priority, 10 compilers at once (his PC stays his). Output: cross-out-kh\<stamp>-<id>.dll (ELF .so inside, renamed on the phone).
export PS2_EE_LIVE="D:/oasis-tools/android/cross-out-kh" PS2_EE_LIVE_SAY_STAMP=1 PS2_EE_LIVE_PREPARE="${1:-D:/oasis-tools/android/prepare-kh}" PS2_EE_LIVE_PREPARE_ONLY=1 PS2_VU_LIVE=0 PS2_VOLUME=0 PS2_EE_LIVE_JOBS=10
export PS2_VU_CXX=D:/oasis-tools/android/sdk/ndk/29.0.14206865/toolchains/llvm/prebuilt/windows-x86_64/bin/clang++.exe
export PS2_EE_LIVE_TARGET_FLAGS="-std=c++20 -DNDEBUG -ffp-contract=off -w -fPIC -fvisibility=hidden"
export PS2_EE_LIVE_TARGET_ARGS="--target=aarch64-linux-android29 -static-libstdc++"
cd /d/oasis-tools/android/cross-game-kh && exec cmd //c "start /b /belownormal /wait D:\\oasis-tools\\android\\cross-pc\\ps2run.exe D:/ratchet-sources/ps2-native-recomp/games/kh/disc/SLUS_203.70 --game-dir D:/oasis-tools/android/cross-game-kh"
