# Handoff brief 2: the real contracts (answers to the helper's seven points)

Everything here was read from the code today. "TBD" means not known or not built: do not fill it in by guessing.
Several things the helper's question assumed do **not exist**; they are listed as such so nobody designs around them.

## 1. Language and build stack

- Game code: the PS2 game's MIPS program, statically recompiled to **C++**, prebuilt per game as `libps2game.a` (ARM64, -O3).
- Runtime: **C++20**, one shared `libps2runtime.a` for all four games (PS2 kernel, vector units, graphics through WebGPU/wgpu-native
  on Vulkan, sound, disc, memory card). Shaders in **WGSL**.
- Per app: `native/android_window.cpp` (**C++**, the glue and all per-game additions) linked with the two libraries into one `.so`
  by CMake + ninja with the Android NDK (clang, target `aarch64-none-linux-android29`).
- App shell: **Kotlin** (Gradle `:app:assembleDebug`, debug APK installed over USB with adb). Launcher page: **HTML/CSS/JS** in a WebView.
- There is **no shared launcher core**: each app has its own launcher code and its own `launcher.html`. No Java, no Rust, no JSON config.

## 2. Layout (relevant only)

Four project folders, same shape: `oasis-ffx-android`, `oasis-kh-android`, `oasis-hp3-android` (Azkaban), `oasis-deadlocked-android`.

| What | Where |
|---|---|
| Per-game native glue and additions | `native/android_window.cpp` |
| Settings rows and how they reach native code | `app/src/main/java/com/oasis/<game>/Settings.kt` |
| Game screen | `.../GameActivity.kt` |
| Launcher (bridge to the page) | `.../LauncherActivity.kt` (Azkaban, Kingdom Hearts), `.../TitleActivity.kt` (FFX, Deadlocked) |
| Launcher page | `app/src/main/assets/launcher.html` |
| Settings storage | Android SharedPreferences, one integer per row key (the index of the chosen option) |
| Game files on the phone | the app's own external files folder: the disc image, the memory-card file, quick saves, logs, launcher pictures/sounds/boot film |
| Saves | a PS2 memory-card file; a copy is made before every start |

**Do not exist:** `skins/<theme_id>/skin.json`, `achievements_state.json`, any config JSON, a `cheat_used_in_session` flag, a "vault"
save format. (A "Launcher skin" setting row exists in FFX and Deadlocked; how it is stored beyond its row key: TBD.)

## 3. Cheat and mod hook contract

The chain, end to end (Kingdom Hearts' Infinite HP is the working example):

1. `Settings.kt`: `Row("infhp", "Infinite HP", "<help>", listOf("OFF", "ON"), 0, restart = true)` in the `cheats` list.
2. `launcher.html`: a row in the page table, `['Infinite HP',['OFF','ON'],'infhp']` (title, options, row key).
3. `Settings.apply()`: `if (get(c, "infhp") == 1) Port.env("OASIS_KH_INF_HP", "1")` — `Port.env` sets a process environment
   variable before the game starts.
4. `native/android_window.cpp`: a function called once per emulated frame from `feed_pad()`:

```cpp
void feed_pad() {            // once per emulated frame, on the emulation thread
    ...                      // hands the controller state to the runtime
    kh_scene_skip(pad_buttons);
    kh_cheats();
}
static void kh_cheats() {    // reads std::getenv once (static), then guarded writes into ps2::g_ram
    ...
}
```

- Memory access: `ps2::g_ram` is the PS2's main memory as a byte array indexed by the PS2 address. Use `std::memcpy` for words.
- Guards today: write only when both value and limit are sane (limit 1..999, value 1..limit), never raise a value that is 0.
- Save/achievement guards: **none exist yet** for Kingdom Hearts, Azkaban or Deadlocked. FFX has two rows, "Cheats for this start"
  (`cheats`) and "Keep cheats out of my save" (`cheatcard`); their native side: TBD in this brief.
- Tests can set any switch for one run without touching saved settings: `am start ... --es env "NAME=1;OTHER=2"`.

## 4. Cutscene / event state

| Game | Known | Not found |
|---|---|---|
| Kingdom Hearts (US) | Working skip in `kh_scene_skip()`: status word at `0x373BF8` (bit 1 = a scene is playing, bit 0 = skip requested), `0x386588` bit 0 = the scene can be paused. START pauses; a second button sets the skip bit; the game's own code ends the scene. | Films (FMV) skip; a prompt drawn in the game's style. |
| Azkaban (US, SLUS-209.26) | Observed on the phone: START during the first train scene shows no pause and no skip prompt. Scenes advance line by line on the confirm button. | Everything about its scene state machine. TBD. |
| Deadlocked (US) | Nothing confirmed. | TBD. |
| FFX (US) | A "Cutscene skip" row (`skip`) exists; on the PC build its skip is a fast-forward, which the owner has rejected. The original game has no skip of its own. | A skip through the game's event script that leaves every flag as if watched. TBD. |

## 5. Setting keys (exact)

Row key → title, as in each `Settings.kt`:

- **All four:** `scale` Drawing size (locked to 1x), `edges` Edges, `smooth` Frame smoothing, `text` Menu text, `nis` Sharpening,
  `navsound` Menu sounds, `autosave` Auto-save.
- **Sound:** `sound` "Game sound" (Deadlocked, Azkaban, Kingdom Hearts), "Sound" (FFX).
- **Picture/look:** `look` "Look" (Deadlocked, Azkaban, Kingdom Hearts), "Picture" (FFX).
- **Screen:** FFX `shape` Screen shape and `full` Full screen 19.5:9; Deadlocked `full` (always on); Kingdom Hearts `full`.
- **Launcher skin:** `skin` (FFX, Deadlocked only). **Launcher music:** `navmusic`.
- **Azkaban only:** `rate` Picture rate (locked to 30).
- **Kingdom Hearts only:** `skip` Scene skip, `infhp`, `infmp`.
- **FFX only:** `skip` Cutscene skip, `gore`, `ragdoll`, `heroes`, `cheats`, `cheatcard`, `rt` (ray tracing: off on the phone).
- **ABOUT throttle readout:** not a setting. Bridge call `info("heat")` → `Heat.text(context)` in `Heat.kt` (reads the fastest
  core's `scaling_max_freq` against `cpuinfo_max_freq`, and `PowerManager.currentThermalStatus`).

Native switch names set from settings (examples): `PS2_SCALE`, `PS2_NIS`, `PS2_SHARP_2D`, `PS2_PICTURE_ASPECT`, `PS2_UI_SQUEEZE`,
`OASIS_PACE_GATE` (0 = frame smoothing off), `OASIS_KH_SKIP`, `OASIS_KH_INF_HP`, `OASIS_KH_INF_MP`.

## 6. Do not touch

- The shared runtime's headers, and the vector-unit thread's sleep/wake path (it already sleeps on a futex; nothing spins).
- The frame-pacing code ("EVEN PICTURES" block in `android_window.cpp` and "DEFERRED PRESENT" in the runtime's `gpu.cpp`).
- The memory-card file format and the backup-before-start step.
- `Heat.kt` and the ABOUT row.
- Never write game memory at an address that has not been checked in the game's own memory; never touch death or story flags;
  never revive a fighter at 0 HP. No internet permission. No overlay UI on top of the game.

## 7. Open tasks where help is wanted

1. **Cheat addresses with sources** for the US discs of Azkaban (SLUS-209.26), Ratchet: Deadlocked and Final Fantasy X: public
   code-device codes (say which device and whether they are encrypted) for HP, money/bolts/gil, ammo, so each can be decoded and
   then checked in memory. For Kingdom Hearts (US): munny and party members 2 and 3.
2. **How each of Azkaban, Deadlocked and FFX ends a cutscene in its own code**: any documented function, flag or script command
   (modding or speedrun community sources), so a KH2-style "START pauses, Skip" can call the game's own path.

How a proposal is tested here: built into `android_window.cpp`, run on the PC headless runner from a saved state or on the phone
with a one-run switch, a picture taken before and after, and a save made with it on reloaded with it off.
