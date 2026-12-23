# Brief for a helper AI: how these phone ports are built

Paste this whole page to the other AI. It says what the ports are written in and how they work, so it does not have to guess.
Rule for the helper: if something is not on this page, say "I don't know, ask for it" instead of inventing it. Anything it proposes gets
checked against the real code before it is used.

## What a "port" is here

Four PlayStation 2 games, each as its own Android app for one phone (Snapdragon, Adreno graphics, Android 17, screen 2340x1080,
adaptive refresh: 120 Hz with a 240 Hz timing tick). They are NOT an emulator app and NOT a rewrite of the games.
Each one is a **static recompilation**: the game's own MIPS machine code (the PS2 "Emotion Engine" program on the owner's disc) is
translated ahead of time into C++ functions, compiled for ARM64, and linked with a runtime that stands in for the PS2's other hardware.
The game's data (models, textures, sound, films) is read from the owner's own disc image at run time; none of it is inside the app.

## Languages

- **C++ (C++20, clang from the Android NDK, built with CMake + ninja):** the runtime and the translated game code. This is where almost
  all the work happens.
- **WGSL:** the graphics shaders (WebGPU shading language).
- **Kotlin:** the thin Android app around it (activities, settings, the launcher's bridge).
- **HTML/CSS/JavaScript:** each game's pre-launcher page, shown in an Android WebView.
- **Bash, PowerShell, Python:** build and test scripts on the PC.

## The pieces of one app

1. `libps2game.a`: the recompiled game. One C++ function per block of the game's MIPS code. It reads and writes the PS2's memory
   through one big array (`ps2::g_ram`, 32 MB, addresses are the PS2's own, e.g. `0x00524094`).
2. `libps2runtime.a`: one shared runtime for all four games. It provides:
   - the PS2 kernel calls and timing (one "vblank" = 1/60 s of game time);
   - the **vector units** (VU0/VU1, the PS2's geometry coprocessors): their microprograms are also translated to C++ ahead of time
     (101 VU1 programs are built in for one of the games); a program the build does not know falls back to an interpreter;
   - the **Graphics Synthesizer** (the PS2's rasteriser) drawn through **WebGPU** (the wgpu-native library, on Vulkan on the phone).
     The default drawing path is a *compute-shader painter*: the PS2's draw commands are rasterised in compute shaders at the PS2's
     own resolution. It is exact but heavy: about a whole 33 ms picture of chip time at 1x. A faster hardware-rasteriser path exists
     only as an experiment;
   - sound (the PS2 sound chip's output pushed to Android's AAudio at 48 kHz), the disc reader, memory-card files, save states.
3. `android_window.cpp` (one per app, C++): the glue. It starts the threads, paces frames, feeds the controller state to the game,
   and holds the per-game additions (below).
4. The Kotlin app: `GameActivity` (the game's surface), a launcher activity with the WebView page, `Settings.kt` (rows of settings
   that become environment-style switches for the native side through `Port.env(name, value)`).

## Threads at run time

- **emulation**: runs the recompiled game code.
- **vu1**: runs the vector-unit programs and unpacks the geometry the game sends (VIF/GIF packets), then passes draw data on.
- **gpu** (drawing) and **submit**: turn the draw data into WebGPU work and hand finished pictures to the screen.
- Threads sleep on a futex when they have no work. Nothing busy-waits by default.

Once per emulated frame the runtime calls a hook (`on_vblank`) in `android_window.cpp`: it posts the picture, waits for the frame's
scheduled time, then calls `feed_pad()`.

## How an addition ("add-on", cheat, scene skip) is written

Additions are **C++ functions in `android_window.cpp` that run once per frame from `feed_pad()`** and read or write the game's memory
at known addresses, or call into the game. Example that exists today (Kingdom Hearts, simplified):

```cpp
static void kh_cheats() {
    static const bool hp = std::getenv("OASIS_KH_INF_HP") != nullptr;
    if (!hp) return;
    std::int32_t now, most;
    std::memcpy(&now,  &ps2::g_ram[0x524094], 4);   // first fighter's HP
    std::memcpy(&most, &ps2::g_ram[0x524098], 4);   // its limit
    if (most >= 1 && most <= 999 && now >= 1 && now < most) std::memcpy(&ps2::g_ram[0x524094], &most, 4);
}
```

House rules for any addition (please follow them when suggesting code):

- **Every address and value must come from the game itself or a cited source, and be checked in the game's memory before it is used.**
  No guessed addresses. Say where each one comes from.
- **Guarded writes only:** write only when the value there is sane (so nothing is written before a game is loaded), never revive a
  fighter at 0 HP, never touch death or story flags.
- **Off by default**, switched by a setting; a setting reaches the native side as an environment-style name (`OASIS_...`).
- **Scene skip must use the game's own skip path** (the way Kingdom Hearts II and III do it: START pauses the scene, the game offers
  Skip, the game's own code ends the scene so every story flag is set as if it had been watched). Never fast-forward, never jump the
  program counter past a scene. For Kingdom Hearts this is done with three bits the game itself uses; for the other three games the
  game's own path has not been found yet.
- **Saves must never break**, with the addition on or later off.
- **A feature may never lower the picture rate**; it is measured on and off before it ships.
- Menus and options live in the game's own style or in the pre-launcher page, never as an overlay drawn on top of the game.
- No internet permission in the apps. Nothing of a game's code or art is put inside an app package.

## What is useful to ask the helper for

- Public, documented knowledge about each game's memory layout or code-device (cheat) codes for the US discs, **with the source
  named**, so each address can be decoded and checked. Raw encrypted codes are fine; say which device format they are.
- How each game's cutscene system decides a scene is skippable and what it does at a skip (function names or behaviour documented by
  the modding or speedrun community), with sources.
- Reviews of small C++ snippets written to the pattern above.
- Android-side advice that needs no root: performance hints (ADPF), thermal headroom, frame pacing.

What the helper cannot know and should not invent: addresses, function names, file names or behaviour inside these games or this
runtime that are not on this page.

## The four games

- Final Fantasy X (US), Kingdom Hearts (US), Harry Potter and the Prisoner of Azkaban (US, SLUS-209.26), Ratchet: Deadlocked (US).
- State today: all four boot and play on the phone at the PS2's own picture size. Kingdom Hearts has a working scene skip and two
  cheats (Infinite HP, Infinite MP, not yet tested in a fight). The other three have no scene skip and (apart from a few
  Final Fantasy X options) no cheats yet.
