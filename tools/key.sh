#!/bin/bash
# THE ONLY WAY a test may press a button on the phone: key.sh <keycode> [keycode...]
# Presses are sent as HELD gamepad presses (--longpress): a plain tap goes down and up inside one game frame and FFX missed
# most of them (A on NEW GAME did nothing; the held one started the game, 2026-12-21). Plain keyboard-source keyevents are ignored.
# It presses ONLY while our own game screen is in front. If he has anything else open (he took the phone), it presses
# nothing and exits 3, and the calling test must stop sending input. Reason: 2026-12-21 23:3x, hero-probe.sh kept
# tapping A and the D-pad for minutes while he was using another app on the phone.
export MSYS_NO_PATHCONV=1
A=/d/oasis-tools/android/sdk/platform-tools/adb.exe
T=$(timeout 20 "$A" shell "dumpsys activity activities | grep topResumedActivity" | tr -d '\r')
case "$T" in *com.oasis.jak/.GameActivity*|*com.oasis.gow/.GameActivity*|*com.oasis.gow/.LauncherActivity*|*com.oasis.sly3/.GameActivity*|*com.oasis.sly3/.LauncherActivity*|*com.oasis.sotc/.GameActivity*|*com.oasis.sotc/.LauncherActivity*|*com.oasis.gta3/.GameActivity*|*com.oasis.gta3/.LauncherActivity*|*com.oasis.okami/.GameActivity*|*com.oasis.okami/.LauncherActivity*|*com.oasis.simpsons/.GameActivity*|*com.oasis.simpsons/.LauncherActivity*|*com.oasis.hp5/.GameActivity*|*com.oasis.hp5/.LauncherActivity*|*com.oasis.jak/.LauncherActivity*|*com.oasis.ps2/.GameActivity*|*com.oasis.ffx/.GameActivity*|*com.oasis.ffx/.LauncherActivity*|*com.oasis.ffx/.TitleActivity*|*com.oasis.deadlocked/.GameActivity*|*com.oasis.deadlocked/.LauncherActivity*|*com.oasis.deadlocked/.TitleActivity*|*com.oasis.azkaban/.GameActivity*|*com.oasis.kh/.GameActivity*|*com.oasis.kh/.LauncherActivity*|*com.oasis.azkaban/.LauncherActivity*) ;; *) echo "KEY NOT SENT: our game is not in front ($T)"; exit 3;; esac
# In a MENU of ours (the FFX pre-launcher) a held press auto-repeats and runs the cursor to the end of the list (2026-12-22: every
# test ended on ABOUT). There the press is one tap.
case "$T" in *LauncherActivity*|*TitleActivity*) HOW="" ;; *) HOW="--duration ${HOLD:-100}" ;; esac  # (2026-12-22: a --longpress held ~1 s and FFX's menus auto-repeated the cursor 5 rows; 100 ms = 6 frames is seen once. HOLD=ms overrides)
for k in "$@"; do timeout 10 "$A" shell input gamepad keyevent $HOW $k; done
