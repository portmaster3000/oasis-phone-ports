# Read me first

This folder is a **read-only copy** of the code a helper needs to see to help write add-ons (cheats, scene skip) for four
PS2-to-Android ports. It is a copy made for reading; the real projects are elsewhere, so edits here change nothing.
Propose code as text; it gets checked against the real project and tested before it is used.

## Order to read

1. `1-how-the-ports-work.md`: what the ports are, languages, threads, the house rules.
2. `2-real-contracts.md`: exact setting keys, the cheat hook chain, what is known about cutscenes, what does not exist.
3. One game folder (start with `kh`, it has the only working cheats and scene skip).

## What is in each game folder (`kh`, `azkaban`, `deadlocked`, `ffx`)

| File | What it is |
|---|---|
| `android_window.cpp` | C++ glue: threads, frame pacing, controller, and every per-game addition. **Add-ons go here.** Look at `feed_pad()`, and in `kh` at `kh_scene_skip()` and `kh_cheats()` as the pattern to copy. |
| `Settings.kt` | The setting rows and `apply()`, which turns a row into a native switch with `Port.env("NAME", "value")`. |
| `Port.kt` | The Kotlin-to-native bridge (JNI declarations). |
| `GameActivity.kt` | The game's screen: starts the native side with its arguments. |
| `LauncherActivity.kt` / `TitleActivity.kt` | The pre-launcher's Kotlin side and its bridge to the page. |
| `launcher.html` | The pre-launcher page (HTML/CSS/JS); the menus where a new cheat row is shown. |
| `Heat.kt` | The read-only "Phone speed now" line. Leave alone. |

## What is NOT here, on purpose

- The recompiled game code and the games' data (they come from the owner's own discs and are never copied or shared).
- The shared runtime's source (large). The only things an add-on needs from it:
  `ps2::g_ram` (the PS2's 32 MB main memory as a byte array, indexed by PS2 address) and the per-frame call into `feed_pad()`.
  If something else from the runtime is needed, ask for that exact piece instead of assuming it.

## Verified game facts so far (use these, do not invent others)

- **Kingdom Hearts (US):** battle HP `0x524094`, max HP `0x524098`, MP `0x52409C`, max MP `0x5240A0` (32-bit);
  scene status `0x373BF8` (bit 1 playing, bit 0 skip), `0x386588` bit 0 pausable.
- **Ratchet: Deadlocked (US):** bolts are being located by comparing two memory states (two saves: 8,865 and 1,807 bolts);
  four candidate places follow the number. Addresses are not final yet: TBD.
- **Azkaban, FFX:** nothing verified yet.
