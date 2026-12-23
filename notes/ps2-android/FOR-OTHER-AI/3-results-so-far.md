# 3. Results so far (answers to the helper's handoff list)

Measured on the PC headless runner of the same port, from saved memory states. "Not tested" means exactly that.

## 1. Deadlocked (US) bolts: write test

Start state: the station hub, save with 8,865 bolts. One run per row: the one address was held at 9,999 every frame for 240 frames,
then all four were read back and the HUD was photographed.

| Address written (32-bit) | 0x171B40 | 0x1FB54C | 0x331208 | 0x33120C | HUD showed | Verdict |
|---|---|---|---|---|---|---|
| 0x171B40 | 9999 | 8865 | 9999 | 9999 | 9,999 | **the game's own bolt count**: the HUD pair follows it |
| 0x1FB54C | 8865 | 9999 | 8865 | 8865 | 8,865 | a separate copy the HUD ignores (what it is: not known, possibly the save block) |
| 0x331208 | 8865 | 8865 | 9999 | 8865 | 8,865 | HUD-side copy, not read back by the game |
| 0x33120C | 8865 | 8865 | 8865 | 9999 | 9,886 with "-1,021" under it, counting back | the HUD's rolling displayed number |

Also true in the second save (1,807 bolts): all four held 1,807.

Save test PASSED: with 0x171B40 held at 9999 the game's own SAVE wrote a file reading "9999 Bolts"; a fresh boot with no write
loaded it with 9,999 on the HUD and in all four places.

Not tested yet: whether 0x171B40 stays
the place on a planet (this game loads per-planet code and some of its variables move per level: known from its level-select
variables); clamps or a maximum; health, ammo, Dread points.

So no Deadlocked cheat is wired yet. A cheat for bolts would be: guarded 32-bit write to 0x171B40 only while the level id word
says a level is loaded, only after the save and planet tests pass.

## Hook timing and wrong-disc guard

- Additions run in `feed_pad()` in `android_window.cpp`, called once per emulated frame on the emulation thread, right after the
  frame's picture was posted and the frame's wait. No other thread writes game memory.
- Wrong-disc guard: each app is one game with its own recompiled code linked in; another game's disc cannot run in it. Value
  guards (write only when the word holds a sane value) are still required so nothing is written before a save is loaded.

## 2. Save and exit path (read in the code)

- `GameActivity.onPause()` calls `Port.playing(false)`. Native: `if (!on && g_playing) ps2::quick_request(QuickKey::save)`.
- `quick_request` only sets a request bit. The emulation thread carries it out at its next frame boundary (so the state is
  always a whole frame). There is no separate save worker.
- The state is written to `<file>.tmp`, forced to disk, then swapped in with one rename; leftover `.tmp` files are deleted at the
  next start. A save cut off half-way therefore leaves the previous save intact, never a half file.
- `run_window()` ends only when the game's own run ends: it joins the emulation thread, then calls `ps2::flush_memory_card()`.
  Leaving the app does not end the run; the process keeps running in the background until Android or the app ends it.
- Open question (not tested): if Android kills the process within the one frame between the pause and the save being served,
  that quick save is simply not made (the older one stays). The 5-minute auto-save and the memory-card flush are separate.
- Teardown of the window surface, the sound stream and the detached threads: not read yet. No claim either way.

## 3. Names

| App | Package | Native lib | Disc fallback name in Settings.kt |
|---|---|---|---|
| Kingdom Hearts | com.oasis.kh | oasiskh | "azkaban.iso" (WRONG leftover, not fixed yet; only used when no .iso is found) |
| Azkaban | com.oasis.azkaban | oasishp3 | "azkaban.iso" |
| Deadlocked | com.oasis.deadlocked | TBD in this note | TBD |
| FFX | com.oasis.ffx | TBD in this note | TBD |

Comments and file headers in the Kingdom Hearts and Azkaban files still name the app they were copied from. The code is the right
game's; the comments are stale.
