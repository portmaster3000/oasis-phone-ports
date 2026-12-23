# OASiS PS2: what it is, exactly (state on 2026-12-21, about 22:10)

Paste this to another AI so it works from facts, not guesses. Everything below was built or measured; where
something is only planned or unproven, it says so.

## What it is

- An Android app for ONE phone (the owner's), personal use, never shared or uploaded.
- **The PS2 emulation core is NOT written from scratch.** It is the open-source ARMSX2 core (the Android line of
  PCSX2, GPL-3, version 2.6.1), compiled from its source on a Windows PC. It uses native ARM64 recompilers.
- **What is our own:** the whole app around the core. No part of ARMSX2's own app or interface is used.
  - App id `com.oasis.ps2`, Kotlin, no third-party libraries, plain Android Views drawn on a Canvas.
  - One C++ bridge file (`oasis_bridge.cpp`) that implements the core's host interface (about 56 `Host::` functions)
    and exposes JNI calls: init, set surface, boot, stop, pause, pad input, stats, set a setting, last error,
    performance hint on/off.
  - The core's tree has only two small marked edits (a build fix for Windows hosts, and a switch that builds our
    bridge instead of their app's native files). Everything else of ours lives outside the core.
- Games and BIOS are the owner's own dumps. Nothing is downloaded. The app has no internet permission.
- Permissions: vibrate, wake lock, and all-files access (see "Folder access" for why).

## The phone

Samsung Galaxy S26 (SM-S942U, T-Mobile USA), Android 17 (API 37), Snapdragon SM8850, Adreno 840, arm64 only,
1080x2340 screen running at 120 Hz. Xbox Wireless Controller over Bluetooth. Not rooted and not going to be: the
bootloader is locked, and the app does not need root.

## What works (each checked on the real phone)

- Final Fantasy X (SLUS-20312) and Jak and Daxter boot and run at 60 fps, 100 % speed, with sound.
- Library screen: finds the games in the folder he chose, cover grid, CONTINUE panel, one tap opens a game.
- Our own folder browser, with a count of games per folder.
- Search tab (live filter), Saves tab (both memory cards, a backup button that never deletes anything, and a way to
  copy in memory cards from another emulator's folder), Settings tab (sharpness/upscale, picture shape, graphics
  mode, fast disc, show frame rate, sound). Settings are read from and written to the core's own settings file and
  applied live.
- In a game the phone's system bars are hidden. The library stays inside them in both orientations.
- Controller mapping by position (A = Cross, B = Circle, X = Square, Y = Triangle, sticks, triggers, D-pad).

## Not done or not tested

- The physical controller in the menus (buttons were pressed over USB debugging, not on the pad).
- Controller rumble, pause/resume, memory cards across a real play session, Tak and the Power of Juju.
- Cover art (tiles show the game's first two letters), per-game settings, save states, an in-game quick menu.
- Widescreen patches and each game's own frame-rate cap (FFX's logic runs at 30; the patch collection has only a
  16:9 patch for it, no 60 fps patch).
- Heat over a long session.

## Folder access (a real finding)

Android's own folder picker lists nothing on this phone: "No items" at every level, also when opened from the shell
with no app involved. The cause inside Android was not found. So the app uses all-files access (a switch only the
owner flips in Android's settings) and its own folder browser.

## Frame pacing: an earlier "FFX drops a frame every two seconds" finding was WRONG (corrected 2026-12-21 22:15)

- What was measured: the core's "maximum frame time" over 2-second windows, during FFX's first 50 s from boot. It
  read 33 to 67 ms in almost every window, on OpenGL and (unproven) Vulkan alike.
- Why that was not stutter: in the core's source, that number is the time between frames it SHOWS
  (PerformanceMetrics::OnFrameShown), and the core skips showing a frame when the picture has not changed
  (setting SkipDuplicateFrames, on by default). A still logo screen, or a scene the game runs at 30 fps, reads as
  33 ms or more with nothing wrong. FFX's first minute is logos and loading; Jak's opening moves at 60, which is why
  Jak "looked smooth" in the same test.
- What did hold up from those runs: speed 100 % throughout; the EE thread about 18-26 % of one core, the GS thread
  7-18 %, the GPU 2-4 %, so the phone is far from its limit; thermal status 0; every run really was on OpenGL (the
  app now reports the API of the device that is open); asking for 60 Hz with Surface.setFrameRate does switch the
  screen from 120 to 60 Hz; the ADPF hint does open a session (the system logged createHintSession with a
  16,666,667 ns target).
- So: whether FFX stutters in play is NOT KNOWN. Neither 60 Hz nor ADPF is proven to help or hurt.
- Built to measure it properly: a pacing recorder in our bridge that times every emulated PS2 frame on the CPU thread
  (expected 16.68 ms apart on an NTSC game) and every present on the GS thread, and counts gaps over 25 ms. It is
  installed.
- RESULT (22:40, OpenGL, 3x internal resolution, 10-second windows): Jak 600 of 600 emulated frames per window, none
  late once loading ends, EE thread 50-63 %, GS thread 75-79 % of a core. FFX in its opening 3D scene: 600 of 600,
  none late, EE 37-44 %, GS 15-28 %; new pictures arrive 33.3 ms apart, which is the game's own 30 pictures a second.
  Late frames occur only during boot and loading. No emulation stutter was measured in either game.
- Widescreen (22:40): the core's switch EnableWideScreenPatches turns on each game's "Widescreen 16:9" patch. Proven by
  screenshot on the phone: Jak and FFX both draw a true 16:9 picture with correct proportions and no late frames.
  FFX's 2D text is stretched about 1.3x in that mode (the patch widens only the 3D view). 19.5:9 is not built.

## The phone-to-PC hero idea (planned, nothing built)

The owner's PC project lets characters from decompiled games act as "heroes" inside other games. The idea: a
character seen in the phone's emulator walks off the phone's edge and appears on the PC screen.

Facts so far:
- The core contains a PINE listener (a small TCP control interface) on Android. Found in the source; NOT yet proven
  on the phone.
- The plan, in order: prove the link over USB; read the game's memory read-only; one simulation on the PC with the
  phone and the monitor as two windows into it; the owner tells it where the phone sits relative to the monitor.
- Rule already set for writing into a game's memory: read-only first; later only a fighter's health value, nothing
  else.
- The PC sandbox this would connect to is s&box now (Garry's Mod was dropped on 2026-12-21).

This comes after the app itself is solid.

## Rules this project runs on

- Never guess: every number comes from the game's or core's own code, or from a measurement on the phone.
- Nothing is called done until it is proven on the phone.
- Saves are never lost: backups before anything that could replace a memory card; the app only ever gets copies of
  his saves from other emulators.
- Tests never change his saved settings (test settings apply to one run only).
