#!/usr/bin/env bash
# game-lib.sh <name>...   Builds, for the phone (arm64, NDK), the static game-code library of a port.sh game:
# D:\oasis-tools\android\port-probe-<name>\libps2game.a from generated\<name>, configured exactly as port-probe-hp3 was
# (its CMakeCache: toolchain, android-29, Release, -ffp-contract=off, port-shim, wgpu-android). Under the shared PC lock, 4 jobs.
# XFL="-include D:/oasis-tools/android/port-shim/dl_vu_exact_arm.hpp" for a game whose generated vu*.cpp use the PC "exact" path (vx_mul, exact::):
# sly3, gta3, simpsons (as Deadlocked: port-probe-dl has exactly that flag and no -ffp-contract). Others: the default -ffp-contract=off (as hp3, kh).
source /d/ratchet-port/lock.sh; take_lock "phone game libraries: $*"; trap drop_lock EXIT
T=D:/oasis-tools/android; C=$T/sdk/cmake/3.31.6/bin
for g in "$@"; do
  B=$T/port-probe-$g; echo "== $g configure $(date +%T)"
  "$C/cmake.exe" -S D:/ratchet-sources/ps2-native-recomp -B $B -G Ninja -DCMAKE_MAKE_PROGRAM=$C/ninja.exe \
    -DCMAKE_TOOLCHAIN_FILE=$T/sdk/ndk/29.0.14206865/build/cmake/android.toolchain.cmake -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-29 \
    -DCMAKE_BUILD_TYPE=Release "-DCMAKE_CXX_FLAGS=-I$T/port-shim -ffp-contract=off" -DPS2_GENERATED=D:/ratchet-sources/ps2-native-recomp/generated/$g \
    -DPS2_GUEST_GAMES=OFF -DPS2_RINGGATE=OFF -DPS2_WGPU_DIR=$T/wgpu-android/x -DPS2_WIN_STATIC=OFF > $T/logs/port-probe-$g-config.log 2>&1 || { echo "== $g CONFIGURE FAILED"; tail -5 $T/logs/port-probe-$g-config.log; continue; }
  # XFL: applied by a SECOND configure. The first one must pass plain, because CMake's compiler check builds without C++20 and the
  # force-included header needs it (measured 2026-12-22: "no member named bit_cast"); the check's result is then kept.
  [ -n "$XFL" ] && { "$C/cmake.exe" -B $B "-DCMAKE_CXX_FLAGS=-I$T/port-shim $XFL" >> $T/logs/port-probe-$g-config.log 2>&1 || { echo "== $g SECOND CONFIGURE FAILED"; continue; }; }
  echo "== $g build $(date +%T)"; "$C/ninja.exe" -C $B -j4 ps2game > $T/logs/$g-game.log 2>&1; echo "== $g rc=$? $(date +%T)"; ls -la $B/libps2game.a 2>&1 | cut -c24-
done
echo "== game-lib done $(date +%T)"
