# His own emulator app for his phone (started 2026-12-22 on his word)

## RIGHT NOW (2026-12-22)

### 2026-12-25 afternoon (NEWEST, read first): instant start + boot films in six games, VU programs in all seven

**What is installed and proven on the phone (each by picture, muted, his cards' md5 unchanged):**
| game | app build | VU1 programs recorded (was -> now) | hidden boot to frame | after the title state | launcher boot film |
|---|---|---|---|---|---|
| simpsons | 11 | 9 -> 24 | 960 + START every 60 from 620 | title in 4 s, 62 pictures/s in the intro | its five films, 38.8 s |
| gow | 7 | 66 -> 107 | 200 | 62.5/s | Sony presents card |
| sly3 | 6 | 64 -> 128 | 1050 | 62/s | Sony presents + Sucker Punch book, 17 s |
| sotc | 6 | 110 -> 126 | 550 | 56/s | Sony presents card, 4.3 s |
| okami | 5 | 1 -> 34 | 1250 | 30/s (a 30/s game) | Sofdec, Dolby, Clover, 11.7 s |
| gta3 | 5 | 17 -> 25 | 880 | 52/s | grid, Rockstar, DMA, RenderWare, 13.7 s |
| hp5 | 5 | 6 -> 10 | none: it has no logos (card notice, then its autosave notice waits for a press) | - | none yet |

**How the start works now (all but hp5):** GameActivity, block "HIDDEN BOOT + TITLE STATE". First start after an install or after the card file
changed: the game really boots behind a black cover (fast-forward, no sound), shown at the measured frame, and the port writes
`files/launcher/title.state` (46 MB) + `title.stamp` (card md5 : app update time : frame). Later starts load that state: on screen within seconds.
Continue (newest auto-save) is untouched. `--ez plainboot true` = the old plain boot (boot-rec.sh recordings use it). app-play.sh tests now start
at that point too: old press timings counted from a cold boot are WRONG now.
**Tools (D:\oasis-tools\android):** `tools-py\hidden-boot-patch.py <android_window.cpp>`, `tools-py\title-boot-kt.py <game> <frame> "<presses>" "<source>"`
(rerun = new numbers), `boot-test.sh <game> <record s> <wait s>` (install, record plain boot, test hidden boot + title state),
`tools-py\boot-make.py <name> <end> <loop> [<start>]` (film from the recording), push-launcher.sh pushes `boot\<game>-boot.mp4` (never boot.txt: it loops).
Frame numbers: PC runs B0 (no presses, picture every 100 frames; `shots\<game>\pcB0.png`); VU records: PC runs V with PS2_VU_RECORD
(old generated files in `generated\<game>-vu-before`).
**Raw boot recordings NOT deleted:** `D:\oasis-tools\android\boot\<game>-raw.mp4` and `-audio.raw` (six games, about 0.6 GB): the tool's removal
check refused my delete command and I do not re-send deletions; they show only his home screen's app icons for 2 s, then the game. His to remove.

**NO DISC FILE ON THE PHONE (his order 2026-12-25 "make sure they dont need iso ... other then opengaol"): THE DATA PACK.**
The engine already reads a folder disc (`runtime\src\disc_folder.cpp`: `disc_manifest.tsv` + `disc_meta.bin` + the disc's own files). Steps per game:
1. PC, from the recomp folder: `python -m tools.ps2_disc_toolkit.cli extract "<his iso>" D:/oasis-tools/android/packs/<game>`
2. `tools-py\pack-slim.py "<his iso>" D:/oasis-tools/android/packs/<game>`: drops padding files made of one byte (manifest line `FILL <sector> <bytes> <value>`,
   our addition to disc_folder.cpp, backup `.bak-fill`; only Hit & Run has one) and PROVES the pack byte for byte ("PACK OK").
3. `tools-py\pack-app-patch.py <game>` (app prefers `files/pack` when `disc_manifest.tsv` is there; else the .iso), `build-app.sh`.
4. `push-pack.sh <game>` (copy as pack-new, count check, rename, folders chmod 777: adb-made folders shut the app out otherwise), install.
5. Proof run: set the .iso aside (`mv <g>.iso <g>.iso.off`), start, picture, logcat "disc image .../files/pack: opens", put the name back.
STATE 2026-12-25 later: PROVEN on the phone with no .iso: simpsons 14, gta3 7, sotc 8, sly3 8 (one command: `pack-proof.sh <game> <wait s>`); okami 7 run started; hp5 and gow wait for phone space (his word: NO .iso is removed from the phone, "keep the iso for later testing"). The private repo now holds ALL twelve apps (sources + APKs), his word "pack all apk". HIS IDEA, NOT BUILT: install like a real Android game = the launcher fetches its data pack itself on first start (file picker from USB/Downloads needs no permission; over Wi-Fi from his PC needs INTERNET = his yes). (Earlier line:) simpsons 14 PROVEN (59 pictures/s with no .iso). Packs made + proven on the PC for all seven (sizes MB: simpsons 1030, gta3 2454, sotc 2548,
sly3 3334, okami 3763, hp5 4413, gow 8127). Other six apps: patched, builds gow 9, sly3 8, sotc 8, okami 7, hp5 7, gta3 7 (check the phone for what is
installed); gta3's proof run was started. Phone had 22 GB free: packs for all do not fit beside the .iso files (30 GB): removing an .iso from the phone
needs HIS word, game by game. Older five (FFX, Azkaban, KH, Deadlocked): not started; KH keeps its data outside the file list (toolkit raw regions).
Jak keeps its .iso (OpenGOAL), his word.

**"GET GAME DATA" SCREEN (2026-12-25, his "both"):** `tools-py\datafile.py make|serve|check` (one stream per game: launcher files + pack, CRC per file),
`tools-py\DataSetup.kt.tmpl` + `tools-py\data-setup-patch.py <game>` (screen, manifest INTERNET, launcher opens it when there is no data),
`getdata-shot.sh <game>...` (install + picture, no presses), `projects\PHONE-GAME-DATA.bat` (his starter for the Wi-Fi way). In: simpsons 16, gta3 8,
sotc 9, sly3 9, okami 8. Proven: copy from a file in the app folder + game start (Hit & Run). Not proven: the system file picker step, Wi-Fi on the
phone (its Wi-Fi was off). Flaw: text under the nav bar on the right. Details in CHAT-LOG. HE THEN SAID he wants no data step at all (game inside
the app): a FULL app built locally for his own phones is the next thing to try (Hit & Run first); never on GitHub.
GitHub releases: `"C:\Program Files\GitHub CLI\gh.exe" release upload builds-<date> apks/<file> --repo dustinpatterson678-crypto/oasis-phone-ports` (check PRIVATE first).

**FULL APPS + DATA FILES ON HIS PRIVATE RELEASE (his word 2026-12-25: "build for on github ... so i dont have to keep transferring iso and apk around"):**
`build-full.sh <game> <N>` = the plain app + assets/game.oasisdata (the data file MOVED in for the build, moved back after) -> `full\oasis-<g>-full-build<N>.apk`;
DataSetup unpacks it by itself on a first start. `full-proof.sh <game> <N>` proves it on the phone. Only for one-part data under GitHub's 2 GB a file:
Hit & Run (full build 17, 1067 MB, PROVEN, on the release, installed on his phone). Bigger games: `datafile.py make <g> datafiles 1900` -> parts under 2 GB,
attached to the release beside the small APK; on the other phone he picks the parts in "Get game data" (that picker step is NOT proven yet).
Made + checked: gta3, sotc, sly3, okami (2 parts each). Uploads: about 8.6 MB/s from here (1 GB = 2 min); one game per command (10-minute limit).
Full apps and data files go ONLY to his private release, PRIVATE checked before each upload; the AI hands them to nobody.

**PRIVATE GITHUB BACKUP (his words 2026-12-25):** staged + committed locally in `D:\oasis-backup\phone-ports` (git, branch main): apps/ (sources of 12 apps),
tools/, notes/, apks/ (built apps for HIS OWN other phones: 11 + simpsons 14). `tools-py\backup-stage.py` remakes the source copy (allow-list; no discs,
packs, saves, films, pictures, sound, .so/.a, generated game code, logs, keys). PUSHED 2026-12-25: private repo `dustinpatterson678-crypto/oasis-phone-ports` (branch main; made in the in-app browser after he signed in; anonymous read checked refused before and after), now holding ONLY the two no-disc apps on his word (apps/simpsons, apps/gta3, tools, notes, apks simpsons 14 + gta3 7); other built APKs wait in `D:\oasis-backup\apks-waiting`. Update steps are in CHAT-LOG. (Earlier note, kept:) no tool here can create a repo (no gh, no GitHub connector tools);
git's credential manager IS signed in, so once he has made an empty PRIVATE repo: check it is not publicly readable, add it as remote, push.
Never in it: game data (packs/.iso), saves. Not passed to other people by the AI.

**LOAD + MEMORY CARD IN THE LAUNCHER (his order 2026-12-25 "even the save page it self it keep opening to the game ... same for opening memory card ... remove those expact saving in game"):**
all seven apps have `Card.kt` (READ-ONLY card reader, save titles from icon.sys), bridge `saves()` and `play("state:<file name>")` (GameActivity extra "state").
Made by `D:\oasis-tools\android\tools-py\launcher-saves-patch.py <game>...` (skips an app that has it). Pages: Hit & Run LOAD GAME + MEMORY CARD channels
(build 12 PROVEN by picture, `shots\simpsons\sv-sheet.png`); GTA III Load tab; Colossus Load Game box (list of slots); Okami Load page (the Scenes layout);
Phoenix "Saved adventures" slip; Sly 3 Load Game band (left/right picks a save); God of War Load page (edited straight in its `assets\launcher.html`: it has
no `-real.js`). Builds simpsons 13, gow 8, sly3 7, sotc 7, okami 6, hp5 6, gta3 6: ALL INSTALLED AND PICTURED on the phone (shots\ld-all.png, ld-two.png).
A save that is on the CARD (made at a save point) still opens the game's title: loading it without the game's menu needs a per-game way in (not built).
TEST RULE: on a Load page never confirm a row: every row there starts the game.

**FOR LATER, his word "for when things are done" (2026-12-25, pasted note, kept in CHAT-LOG):** other-phone readiness: a first-run capability probe instead of his phone's numbers, snapshots scoped per device/build, logging of unknown VU programs and crash context, per-game input/display profiles. Not started; nothing is uploaded without his own word.

**NEWEST ORDER (2026-12-25, not started):** "take the speical features page and cheat out of each game and conpect art pages and put them in the pre luancher": each game's own Special Features/extras, cheats and concept-art pages as launcher pages, read from his disc on the phone (never in the APK). Study each disc first (God of War Treasures, Sly 3 extras, Hit & Run gallery/cards/films, Okami gallery, Phoenix Room of Rewards, GTA III cheats, Colossus).

**Still owed (his orders):** cheats/options moved from the games into the launchers (Hit & Run's and GTA III's launchers already list Cheats: check
what each does); fill-screen from the first picture (Hit & Run and Sly 3 draw 4:3 with bars; hp5's own option is already "Wide"); cutscene skip the
KH2/KH3 way in each game; page mistakes: God of War Options backdrop (over-zoomed fire) and stray "X = Select", Hit & Run room picture (baked-in
"Accept", cropped), Okami (logo overlaps the Continue row, cramped card scroll); hp5 boot film; the older five apps (FFX, Azkaban, KH, Deadlocked, Jak)
have no hidden boot/boot film of this kind yet; speed on the phone not measured in play for gow/sly3/sotc/okami/gta3/hp5 after the VU work;
longer record runs (later levels will meet more unknown programs); his 06:05 Hit & Run crash (surface lost after a quick save);
each run leaves an 8.6 MB card copy in quick/states (run_*.inputs.ps2): cleanup rule needed.

### 2026-12-25 later (NEWEST, read first): Hit & Run fixed; hidden boot; his new orders

**His orders since (all ports):** boot logos play BEFORE the launcher, animated, full screen from the first picture; the game then does NOT show its
own logos again; cheats and such options move from the games into the launcher; cutscene skip inside each game as KH2/KH3 (START pauses, offers Skip).

**Hit & Run lag: FIXED and measured on the phone (build 10 installed).** Cause 2 was the VU interpreter: the build knew 9 recorded VU1 programs.
A PC run with PS2_VU_RECORD through the menu room into a new game recorded 15 more; `build\tools\vurecomp.exe <vu1 dir> generated\simpsons --vu0-dir <vu0 dir>`,
then game-lib.sh (run it FROM D:\ratchet-sources\ps2-native-recomp or its second configure fails) and build-app.sh. Phone, muted, rested: title 33.8
pictures/s (was 24), loading/bee intro 51.7 (was ~6), fly-in 61, tutorial in play 46.6. Old generated files: `generated\<game>-vu-before`.
**Same gap in the others:** GTA III 17 -> 25 programs (app build 4 installed, speed not measured on phone), Okami 1 -> 34 (build 4 installed, not measured).
OWED: record runs for hp5 (6), gow (66), sly3 (64), sotc (110), each further into play; longer runs for all (more levels = more programs).

**Hidden boot (Simpsons build 10, works, TOO SLOW):** `OASIS_BOOT_HIDE="960,620:8,680:8,...,920:8"` set in GameActivity (not on Continue); native side in
android_window.cpp (tool: `tools-py\hidden-boot-patch.py <file>`; Port.kt `bootOver()` and GameActivity's black cover + env are by hand per app).
The game really boots (card check included), fast-forwarded, no sound, behind a black cover; START at the measured frames skips its films; shown at
frame 960 = "Press START button" (PC run B1; unskipped the films pass frame 2600). Phone: no logos seen, title correct, BUT 34 s of black
(960 frames at 28/s: the 600-frame legal screen costs ~75 ms a frame in texture uploads and cannot be skipped by a press). NEXT: make that wait
short: (a) a saved state taken at the title, used only while the card file is byte-identical to when it was taken (else the game would hold stale
card data: saves at risk), hidden boot otherwise; or (b) find why the legal screen re-uploads ~10 MB a frame. Then each other game: measure its
title frame and skip presses on a PC run (pictures every 60 frames, as B1), add the env, test on the phone.
TRAPS: with no picture handed over (or 1 in 30) the game outran the drawing thread: "mmap failed: Out of memory" 8 s in; post_present every frame.
With faster loading my old phone press sequence overshot into a NEW GAME (nothing saved; his card md5 unchanged 2402809a...).

**Launchers:** God of War: boot film now plays (the real "Sony Computer Entertainment America Presents" card, cut from a recording of the game's own
start) and hands over to the menu; boot.txt (loop point) must NOT be pushed or the film loops for ever. Heat line v2: shown only while the phone
holds back (pages patched for all seven; rebuilt+installed so far: none with v2 except what is built after 10:47; GoW build 5 built, not installed).
OWED: boot films for the other six (Simpsons' is the Vivendi/Fox/Gracie films seen in PC run B0), GoW Options backdrop (over-zoomed fire) and stray
"X = Select", Simpsons room picture (baked-in "Accept", cropped), review of the other five pages, cheats/options into the launchers, fill-screen at start
(Hit & Run draws 4:3 with black bars), his 06:05 Simpsons crash (surface lost after a quick save).

### 2026-12-25 (newest): HIT & RUN LAG (his "lag even in the main menu", "1 2 fps in game menu", "so slow for loading transitions it seems like it freezes")
- **TWO CAUSES, both measured on the phone, neither is heat (thermal 0, chip 58 C) and neither is frame smoothing (same with OASIS_PACE_GATE=0):**
  1. **Title and legal screens (24 and 11 pictures/s):** GPU work from uploads the game repeats (about 2000 a frame for 11 textures).
     FIX DONE: `PS2_UPLOAD_SAME=1` (runtime gpu.cpp: `id_upload_same`, `batch_draws_over`, in `queue_upload`; backup gpu.cpp.bak-same) leaves out an
     upload whose bytes are already at that place (the decode cache's identities). Off by default; ON in the Simpsons app (Settings.kt apply).
     PC proof: title frame 2300 byte-identical (md5 04a90891...), dispatches 2100 -> 1058. Phone: title 24 -> 33.8 pictures/s. Simpsons build 6 installed.
     The shared PC runtime `build\runtime-native-2312855225\libps2runtime.a` and the phone `port-probe\libps2runtime.a` were rebuilt with it (switch off = as before).
     NOTE: `build\native-simpsons\simpsons-ref.exe` is the OLD program (before the fix); `ps2run.exe` there is the new one.
  2. **Menu room, loading screens (5.8-7.6 pictures/s):** simpleperf on the phone (`simpleperf record --app com.oasis.simpsons -p <pid> --trace-offcpu`):
     the "ps2 vu1" thread is 100 % busy, 65 % of it in `ps2::vu::run_fast` = THE VU INTERPRETER; the emulation thread only waits for it. The build has
     52 VU1 programs compiled in; the menu room/loading use ones it lacks, and the phone has no compiler, so they are interpreted.
     FIX IN HAND: PC run with `PS2_VU_RECORD=games\simpsons-t-phonesnd\vu1` (a copy of games\simpsons\vu1 + new ones) through the menu room into a new game,
     then `vurecomp <vu1 dir> generated\simpsons --vu0-dir <vu0 dir>`, `XFL=... game-lib.sh simpsons`, build-app, measure the menu room again.
     **THE SAME GAP IS LIKELY IN ALL SEVEN NEW PORTS** (their VU sets came from short first runs): check each with simpleperf or the log line
     "[vu] compiled in: N" against a longer PC record run. Okami/GTA/Colossus/GoW/HP5/Sly 3 to do after Simpsons.
- Wrong model, do not reuse: "19 microseconds per GPU dispatch" (the menu room does 2736 dispatches in 5 ms on the submit thread).
- Press timing: app-play's presses need `HOLD=400`; the sequence `w25 108 w7 108 w7 108 w7 108 w12 fps shot 108 w4 shot w45 fps shot` reaches the menu room.
- Heat line: `tools-py\heatline.py` added the phone's own heat text (Heat.text, top centre, amber when held back) to all seven launcher pages;
  only Simpsons is rebuilt/installed with it so far (build 5+). make-real.py regenerates pages WITHOUT it: run heatline.py again after make-real.
- **HIS ORDER ON THE LAUNCHERS (same day):** every boot/logo sequence animated (boot.mp4 through boot-rec.sh + boot-make.py, as FFX/KH/Deadlocked/Azkaban),
  God of War's stills show the game's "New Game" title (our port goes straight to the title: recorded `boot\gow-raw.mp4`, 100 s, title by 4 s, no logos seen),
  some pictures zoom in too far, some UI incomplete or senseless: go over every page of all seven by picture. NOT STARTED beyond the GoW recording.

### 2026-12-23 ~21:00 STATE (newest): FULL SCREEN (his "fill the screen", then "the screen are over fillling to zoom in", then "now ui emelemt are showuing during cutscenes")
- Installed: Azkaban **33** (Full screen is the DEFAULT, new launcher row "Picture shape": FULL SCREEN / 4:3), Deadlocked **32** (Infinite health cheat,
  off by default, NOT tested in a fight), KH 17 (source has an unbuilt "kh.iso" fallback fix), FFX 57.
- AZKABAN WIDE, PROVEN (runs wide9, def28: loading, train scenes, corridor; 30.3/s, 0 dropped): NOT a zoom. The game itself draws wider:
  `oasis_hp3_wide` (0/1/2, set by OASIS_HP3_WIDE, the row sets 2) switches four constants in generated\hp3 (unit_0046 0021ACAC, unit_00B6 003DB0C4,
  unit_000D 00134338, unit_000A 00129E9C) and the data word 0x4C73B0; PS2_PICTURE_ASPECT=2.1666667 + PS2_UI_SQUEEZE=0.615385 keep 2D pieces in shape.
  Scene bars: the runtime drops them (`ps2_drop_bars`, gpu.cpp squeeze_draw "SCENE BARS") only while the game's own scene byte 0x4D93C0 is up.
  WRONG WAYS, do not retry: zoom (ps2_picture_zoom: cut HUD and text, he rejected it); the public "Remove Blackbars" byte (zeroing 0x4D93C0 shows HUD
  icons in scenes); 0x4D93C4 as a scene flag.
- AZKABAN FILMS DONE in build **34** (installed; run film6 PASS): the app sets ps2_film_fill = 1.625 only while the game's own film marker, the word
  at 0x5142F0, is 1 (found by seven PC snapshots, logs\hp3-f*.state). Recheck: loading page at 92 s had its bottom border cut in that run.
- (history of the film hunt) AZKABAN FILMS: the two opening films are one textured sprite (type 6, attr 156, x 1728..2368, y 1824..2272) and come out 1.625x too wide
  with their own bands. `ps2_film_fill` (runtime, squeeze_draw "FILMS FILL THE SCREEN") makes that sprite taller; the films then look right (run film3)
  BUT the same sprite carries the loading page and all of play, so it needs a film detector. Tried: build 30 no detector (enlarged play: wrong);
  build 31 per-copy detector (never on in films, on in the corridor: wrong; the game makes ~2 such copies a frame). Build 33: detector over several
  copies; OFF by default, test switch OASIS_HP3_FILM=1.625. Run film5: never switched on (films upload to 3 places, rule said 2; the 3D counter
  reads 0 even in play). PARKED after three tries. Next: find the game's own film-playing state in the program instead of drawing statistics.
- **THE OTHER DISCS: STARTED 2026-12-22 ~22:35 on his word** ("i keep wanting to finishing the other 8 games in the folkder list for porting
  make mock up dessgin for each pre lnuancher in a simlier fanijsh ... ill yoy pick wich to start surpise me"; "rememeebr to use each game
  own menu music sound effect and stuff like for each lnuhcer like we did kh1 or ffx ... god of war and sly i am ecxited"; Jak 1 and II he
  will test himself before add-ons). Discs not yet ported (7): God of War, GTA III, HP Order of the Phoenix, Okami, Shadow of the
  Colossus, Simpsons Hit & Run, Sly 3.
  - ORDER: Shadow of the Colossus (my pick: port tree README "plays well ... 30 minutes", smallest known-good disc), then God of War and
    Sly 3 (the two he named), then GTA III (README: plays well, saves, 16:9), Okami, Simpsons, HP Phoenix.
  - PER GAME: (1) PC bring-up with D:\ratchet-port\port-<name>.sh (scripts\port.sh under the shared lock, through run-bash.ps1 -Jobs 4);
    (2) reference pictures of its real title/menus; (3) launcher mock-up in mockups\ from those pictures, with its own menu music and
    sounds read from his disc (never in the APK); (4) phone app as the four before.
  - HIS BRIEF FOR THESE LAUNCHERS (22:35-22:45, his words): "custom as if dev teelased prellunacher adn boot sewuqqnxce"; "full ffancy
    mode"; "stick to game dev art style on makin icons and luncher mock ups effevts nav sound and selct lunacher music come from each
    games own games files"; "show me the mocks like you been doign dont smimkp on the art at all"; "special amaiton effect and viusal
    amtion for prelunchers for each game custom 3d wallpaper live video loop of stomthing from the game ... more pasza magic ontop more
    love ... like a real artist would". SO EACH ONE GETS: its own boot sequence; a LIVE backdrop = a seamless video loop recorded from
    the game itself (headless frames -> a file in the app's folder, never in the APK); motion that belongs to that game (not one shared
    effect); icon from the exe icon rule or the game's own emblem; nav sounds + menu music from his disc. Mock-up shown to him as pictures.
    ALSO (22:50): "save icon head icon profile like we did with ffx go where it make sense and fallow countlity it must allways make
    sesne": each launcher reads his real save (place, time, the hero's face or the game's own save icon, that game's own counters) and
    puts each piece where that game's own screens would put it; nothing that contradicts the game (no party heads in a game with no party).
    PC ports list: D:\ratchet-port\port-chain.sh (gow, sly3, gta3, okami, simpsons, hp5 queued behind sotc); pictures: ref-shots.sh.
  - SOTC (22:36 BUILT, rc=0, build\native-sotc, 166 units; runs from power-on through the opening to the title and its menus, headless).
    Reference pictures: D:\ratchet-port\ref-sotc (1x) and ref-sotc-wide (PS2_SCALE=2; title 1900-3000, Load Game map 2300-2700,
    Options 3100+); script D:\ratchet-port\ref-shots.sh <name> "<iso>" <frames> <every> "<presses>" "<extra>" <tag>.
    MOCK-UP v1 SHOWN TO HIM 23:10: mockups\sotc-prelauncher-mock-v1.html (+ sotc-frames\, stills sotc-mock-v1-*.png, made with Edge
    headless: msedge --headless=new --screenshot, page takes ?p=main|load|options|scenes|boot1|boot2&sel=N). Logo keyed off frame 2100.
    OPEN: his verdict; the game's own font, cursor/confirm sounds and title music (all inside NICO.DAT, 2.67 GB, not located; method
    for sounds = two PS2_DUMP_AUDIO runs, see "How a game's own menu sounds are got"); a real save screen picture (test card was empty);
    the 16 starts for Scene Select; the seamless backdrop loop; whether the game's own 16:9 option fills the phone; cheats need addresses.
  - GOW (22:38 BUILT, rc=0): runs through the opening film to its main menu. Pictures ref-gow-a (no buttons: fire + Kratos, then
    logo and "New Game") and ref-gow-b (menu = New Game / Load / Options / Treasures one at a time with arrows; Treasures page).
    Difficulty names seen in the game: Mortal (easy), Hero (normal), Spartan (hard), God (very hard).
    MOCK-UP v1 SHOWN 23:40: mockups\gow-prelauncher-mock-v1.html (+ gow-frames\, gow-mock-v1-*.png), laid out as the game's Treasures
    page. OPEN: boot stills (frame_boot*.jpg came from the pressed explore run and are not all film: recut from ref-gow-a/ a no-press
    film run), the game's font, sounds, a real save/load screen, chapter list, the seamless fire loop.
  - SLY3 (22:42 BUILT, rc=0): boot = Sony line, Thievius Raccoonus book, Sucker Punch page, mask; an unformatted card brings a format
    question (triangle = No); title = live fly-over of Kaine Island at night in rain with the logo top centre and "Press START button
    for New Game / Press SELECT button for Menu" between thin blue lines (ref-sly3-b). The title only comes up after START (the fly-over plays first; SELECT before that starts a new game:
    runs c and d). Run e (triangle 1800, START 2700, SELECT 3200) = the MENU: Sly's blue silhouette on a horned frame, purple night,
    yellow band, logo at the foot, a rolling yellow list (Vibrations, Two Player, New Game..., Load Game..., Speakers, Music Volume,
    Effects Volume); a setting opens in a black band between blue rules with an orange heading.
    MOCK-UP v1 SHOWN 00:20: mockups\sly3-prelauncher-mock-v1.html (+ sly3-frames\, sly3-mock-v1-*.png). KNOWN FLAW: a hard edge where
    our black list panel meets the top of the logo. OPEN: font, sounds, real save/load screen, episode list, the fly-over loop.
  - ALL SEVEN DISCS BUILT on the PC (port-chain.log: simpsons rc=0 23:00, hp5 rc=0 23:06). Stills for any mock-up:
    `bash mockups/render.sh <game> "<query>:<name>" x4` (Edge headless + 2x2 sheet).
  - OKAMI MOCK-UP v1 SHOWN: mockups\okami-prelauncher-mock-v1.html (+ okami-frames\). From ref-okami-a (no presses until START at
    1200/1500): Now Loading stamp, memory-card scroll, Clover, blank scroll (paper + patterned bands), title painting, the menu scroll
    (New Game / Continue / Options, green arrow), the painted village with petals. OPEN: font, sounds, save screen, scene list.
  - GTA III MOCK-UP v1 SHOWN: mockups\gta3-prelauncher-mock-v1.html (+ gta3-frames\). The game has NO title menu: START in play opens
    the menu (ref-gta3-b frame 4000: slate panel, orange bar, tabs Stats/Load/Briefs/Controls/Audio/Display); loading paintings at
    ref-gta3-b 1000-1900; boot + logo in ref-gta3-a. NOTE ref-gta3-a frames are a different size from ref-gta3-b (1280x894).
  - SIMPSONS: title "Press START button" up from ~3100 (ref-simpsons-b); HP5: "Press START button" from ~2300 but START at 2400 did
    not take (ref-hp5-b). Later-START runs: ref-chain5.sh -> ref-simpsons-c, ref-hp5-c.
  - SIMPSONS MOCK-UP v1 SHOWN: mockups\simpsons-prelauncher-mock-v1.html. Menu = ref-simpsons-c frame 5000 (START at 3600): the
    living room through a TV screen, item name between green arrows, left/right changes it, its thing in the room lights up (newspaper
    = NEW GAME). NOT SEEN: the other items and what lights up for each.
  - HP5 MOCK-UP v1 SHOWN: mockups\hp5-prelauncher-mock-v1.html. ref-hp5-c (START at 3000): title 3200-3400, Daily Prophet front page
    3700, menu on the tilted paper 3900-4400 (New Adventure / Continue Adventure, pointing hand), save list page 4500, "Public notice"
    slip 4600+. The slip in the mock-up is OUR drawing after it.
  - ALL SEVEN MOCK-UPS ARE OUT.
  - **HIS VERDICT 2026-12-22 night: "yes these are prefect keep fallowing rhis stil for each dont stop workng keep working over niht".** The seven
    mock-ups are the approved style. THE REAL APPS, started the same night, God of War first, then Sly 3, SOTC, Okami, GTA III, Simpsons, HP5:
    - `D:\oasis-tools\android\game-lib.sh <name>...` = the game's code for the phone (`port-probe-<name>\libps2game.a`, configured exactly as
      port-probe-hp3, under the PC build lock; start it detached through `D:\ratchet-port\game-lib-a.sh`, a wrapper with no arguments, because
      run-bash.ps1's -ScriptArgs with a space breaks under Start-Process). gow: rc=0 in 2.5 min (367 MB). sly3: started straight after.
    - `new-app.sh <name> "<Label>" <icon.png>` = `D:\oasis-<name>-android` copied from the Azkaban app (package com.oasis.<name>, liboasis<name>.so,
      prefs/disc/card names). It switches OFF Azkaban's own memory code (hp3_rate/hp3_wide are never called; OASIS_HP3_WIDE not read) and LOCKS
      Picture shape at 4:3 until that game's own wide picture is found and proven. `build-app.sh <name> <N>` builds it (log logs\<name>-app-N.log).
    - `app-run.sh <name> <tag> <sec>...` = guarded first run (muted, no presses, pictures by shot.sh, closes the game it started; KEEP=1 leaves it).
      shot.sh and key.sh accept the seven new packages (backups shot.sh.bak-1222, key.sh.bak-1222).
    - Icons: OURS, drawn (nothing from the games), `D:\oasis-tools\android\icons\icon.html?g=gow|sly3` -> gow.png, sly3.png. The Sly 3 "3" sits
      off-centre: redo. (His rule "exe icon as the app icon" has no exe icon for these: phone-only ports.)
    - **GOD OF WAR ON THE PHONE, 23:40 (build 2 installed):** the GAME boots to its own title menu in under 15 s, 4:3, muted run, no presses
      (app-run.sh gow first; shots\gow\first-sheet.png; log: disc opens, AAudio, WebGPU). NOT done: any press in the game, New Game, speed,
      sound heard, saving. The LAUNCHER is real (assets/launcher.html from the mock-up; copy for PC stills: mockups\gow-launcher-real.html
      ?p=main|opt|scn|cht|abt&sel=N): rows Continue / New Game / Load / Scene Select / Options / Treasures / Cheats / About; Options change real
      Settings.kt keys; Scene Select and Cheats say "Not built yet"; no made-up save values. Proven by picture on the phone (shots\gow\l2-sheet.png):
      boot stills, fire, Kratos, logo, spear tips, Options, a setting changed and set back. NOT proven: sounds/music heard (test was muted; the
      menu sounds are NOT muted by --ez mute, only the music), the Play rows (never confirmed in a test), touch.
      Its own sounds are cut: gow-launcher-sounds\ move (9.96 s), end (list end, 24.96), ok (X on Treasures, 34.96), back (triangle, 46.62),
      music (2.0-54.5 s of the title, a plain cut, loop point NOT found) from logs\gow-menu-sounds-A/B.wav. pc-menu-sounds.ps1 must be called
      with `powershell -Command "& '...ps1' ... -Presses 'a','b'"`: with -File the list arrives as one string and the run prints usage.
      **The launcher folder MUST be made by the app (`run-as com.oasis.<name> mkdir .../files/launcher`): made by adb's shell the page got no pictures.**
      `app-launcher.sh <name> <tag> <steps>` = guarded launcher test. Open: boot film (boot stills still carry the title frame), backdrop loop
      film, the game's font, real save values (card is empty until his first save), chapter list, wide picture, icon verdict.
    - **GOD OF WAR PLAYS, 23:58 (test p1, muted):** `app-play.sh gow p1 18 shot 96 6 shot 96 8 shot w15 shot fps w20 shot fps w20 shot`: title -> X
      New Game -> difficulty list (Hero) -> X -> opening film -> "Three Weeks Earlier / The Aegean Sea" -> the ship fight with the HUD, ~90 s from
      start (shots\gow\p1-sheet.png). `app-fps.sh gow 10`: film 30.3 pictures/s (305 frames all at 33 ms); next 10 s 48.5 (350 at 16 ms, 126 at
      33 ms, the film ending into play). NOT measured: a steady fight, sound, saving, any press in play, heat over minutes. Picture is 4:3 with
      black sides (wide picture not found yet).
    - **SLY 3 ON THE PHONE, 23:50 (com.oasis.sly3 build 2, D:\oasis-sly3-android):** its generated vu*.cpp use the PC "exact" maths (vx_mul, exact::),
      as Deadlocked's; so do gta3 and simpsons. Their game code is built with `XFL="-include D:/oasis-tools/android/port-shim/dl_vu_exact_arm.hpp"`
      (game-lib.sh applies it in a SECOND configure; wrapper game-lib-b.sh). gow, sotc, okami, hp5 use the default. The game boots: Sucker Punch
      logo, then its own "memory card is unformatted, format? square = Yes" (shots\sly3\first-sheet.png). NOT done: any press, formatting, title,
      play, speed. Launcher real (mockups\make-sly3-real.py + sly3-real.js -> assets/launcher.html; PC copy sly3-launcher-real.html
      ?p=title|menu|band&sel=N): title, A opens the rolling list, A opens the band, A again acts (play rows need two presses), left/right change a
      setting; proven by picture on the phone (shots\sly3\l1-sheet.png). Music: sly3-launcher-sounds\music.wav = 53-93 s of run A (title after START
      at frame 2700). CLICK SOUNDS NOT CUT: runs A/B differ everywhere after SELECT (frame 3200), the music is not sample-equal once the menu opens;
      needs another way (parked). The phone shows a script fallback font for the page's lettering: the game's font is still to do. Flaw kept from
      the mock-up: the logo overlaps the bottom of the list panel.
    - **ALL SEVEN START ON HIS PHONE, 2026-12-23 00:30.** sotc build 2, okami 2, hp5 2, gta3 2, simpsons 3 installed; every disc copied
      (phone: 18 GB free after all seven). All five game libs rc=0 (gta3, simpsons with XFL). First runs, muted, NO presses, by picture
      (shots\<game>\first-sheet.png): **Colossus** plays its opening film (hawk, Wander on Agro); **Okami** Dolby logo, then the legend
      scrolls and the 3D intro; **Order of the Phoenix** stops at its own autosave notice ("Continue"); **GTA III** RenderWare logo, title,
      intro credits; **Simpsons** stops at "Memory card ... is unformatted. Continue / Retry" (it offers NO format: saving there needs a
      formatted empty card from us; Sly 3 offers to format). NOT done for any of the five: a press, play, speed, sound, saving, heat.
    - **REAL LAUNCHER PAGES for all seven**, proven by picture on the phone (shots\sotc-okami-l1.png, shots\hp5\l1-sheet.png,
      shots\gta3-simpsons-l1.png, shots\simpsons\first-sheet.png): pictures from his disc (files/launcher), Options rows change the real
      settings (Look changed and set back in every test), play rows call A.play, scene/level/cheat rows say "Not built yet", card boxes
      show the app's real card info, no made-up save values left. HOW: `python make-real.py <game>` (projects\ps2-android\mockups) takes
      the approved mock-up's head/styles/markup, strips TEST notes and made-up values (table HEAD in the script), appends
      `<game>-real.js`; writes the app's assets/launcher.html and mockups\<game>-launcher-real.html (PC stills: real-stills.sh).
      Rows are built once per page and only the highlight/value changes on a move (his smooth-menus rule). `push-launcher.sh <game>`
      installs the APK and copies frame_*.jpg, cut-out *.png (as frame_<name>.png; png-frames.py taught the five bridges to serve
      PNG) and <game>-launcher-sounds\*.wav into files/launcher (folder made with run-as). TRAP: with MSYS_NO_PATHCONV=1 exported,
      build-app.sh fails (strip cannot find /d/...; an old APK gets installed): never export it before build-app.sh.
      STILL OWED per game: click sounds + menu music from the disc (only God of War has them), animated boot film, live backdrop
      loop, the game's own font (phone shows fallback fonts), real save values, scene lists, cheats, wide picture, icon verdict.
      GTA III: the HUD shows the phone's real clock; money/health/stars were made up and are gone. Order of the Phoenix: Picture
      Shape row left out (six rows fit the slip).
    - **SLY 3 PLAY TEST 00:35 (p1, muted):** square at "format?" formats the app's own card, the opening scene plays (shots\sly3\p1-sheet.png),
      53.2 pictures/s over 10 s (gaps mostly 16-20 ms). **SIMPSONS CARD, cause read, not fixed:** the runtime emulates a real card
      (runtime\src\iop\sio2.cpp, line 306 on: a new card file is an ERASED card, line 575 logs "(new, unformatted)"); Simpsons has no
      format screen, so with a new file it can never save. NEXT: give the Simpsons app a formatted EMPTY card when it has none (a card
      a game formatted itself, e.g. Sly 3's format on a PC test copy stopped before any save; formatting is the console's, not the
      game's; check the file with sio2.cpp's own test before using it); then check the other six the same way (HP5, GTA III, Okami,
      Colossus, God of War: does each offer to format or need the same card?).
    - **SIMPSONS CARD FIXED + ALL SEVEN TAKE PRESSES, 2026-12-23 02:10-03:10.** The PC port already has the card tool:
      `scripts\mcformat.py card.ps2` makes a formatted EMPTY card, `check` verifies it (result "fine"; its superblock start equals the
      card Sly 3 formatted). `tools-py\blankcard.py <app folder>` puts it in the APK as assets/blank-card.ps2 (nothing of a game in it)
      and adds Settings.blankCard(): copied to the card file ONLY when that file is missing or 0 bytes. Applied to all seven new apps
      (simpsons build 4, the other six build 3, installed). DEAD END, do not retry: getting an empty card from a game's own format
      (Sly 3 creates its save folder the instant it formats; snapshots between are half-written).
      PLAY TESTS (muted, phone rested before each, **HOLD=400**: a 0.1 s test press is missed by Simpsons' title, the PC reference run
      with the same presses passes it, so it was the test, not the game):
      Simpsons p4: title -> START -> cloud intro -> menu -> NEW GAME -> opening film, 62.5 pictures/s; 7.8/s for the seconds the menu
      room loads. GTA III p1: two crosses and it is IN PLAY (Claude on Callahan Bridge, HUD, radar), pause menu 62.5/s; play speed
      not measured. HP5 p1: notice -> castle film -> title -> START -> "New Adventure / Continue Adventure" -> "enable autosave?"
      (41/s there). Okami p1: title -> New Game -> "Long, long ago..." story, 30.3/s (every frame 33 ms). Colossus p1: title ->
      New Game -> the bridge and temple opening in the game's engine, 49/s. Sly 3 p1: format -> opening scene 53/s.
      Card fingerprints unchanged by the Simpsons tests (no save made). Pictures: shots\<game>\p1-sheet.png (simpsons p4-sheet.png).
      NOT DONE: real play with a stick, saving and loading on any of the seven, sound heard, heat over a long session, each game's
      own frame rate looked up (is Okami's 30 and Colossus's 49 what the PC port gives?).
    - The other five: game code building 23:50 (game-lib-c.sh -> D:\ratchet-port\game-lib-c.log: sotc okami hp5, then gta3 simpsons with XFL).
      Heredocs containing `$$('*')` or `${q%%:*}` get refused by the tool's removal check: put page scripts in files (Write/Edit), not heredocs.
    - God of War: app build 1 INSTALLED on his phone 23:31 (com.oasis.gow, TEST launcher = Azkaban's page still). Disc image being copied to
      Android/data/com.oasis.gow/files/gow.iso (8.0 GB; phone had 47 GB free). NOT RUN YET. Menu-sound runs A/B on the PC started
      (pc-menu-sounds.ps1, exe copy build\native-gow\gow-snd.exe, presses as reference run b). Next per game: his verdict, then boot film frames, the backdrop loop, font,
    sounds (PS2_DUMP_AUDIO pairs), real save screens with a TEST save, scene lists, icon, then the phone app.
  - GTA3 (22:47 BUILT, rc=0; explore run reaches gameplay at Callahan Bridge), OKAMI (22:55 BUILT, rc=0; plays its ink-scroll opening
    story); reference runs ref-chain3.sh (ref-gta3-a, ref-okami-a). simpsons and hp5: see port-chain.log (port-chain.sh, log D:\ratchet-port\port-chain.log).
- QUEUED on his word (2026-12-23 night): after the four are finished, phone-only ports + own launchers for the other discs in
  C:\Users\dusti\Documents\PS2 Games: HP Order of the Phoenix (first), Jak 1 (OpenGOAL track, projects\jak), God of War, GTA III, Okami,
  Shadow of the Colossus, Simpsons Hit & Run, Sly 3. Nothing started.
- Loading page and other full-width flat pages: still stretched 1.625x in Full screen. His pick by picture (stretched / cut to fit / side bars): not shown yet.
- Test switches (one run, never his settings): `--es env "A=1;B=2"` WITH the inner quotes. OASIS_STDERR=/data/data/com.oasis.azkaban/files/err.txt
  catches the runtime's log (read with run-as cat). PS2_UI_SQUEEZE_LOG=1, PS2_WIDE_SHAPE_LOG=1 (shape of every wide piece), OASIS_HP3_BARLOG.
- ADPF performance hints: measured A/B on Azkaban, no change; switch stays off (comment in android_window.cpp).
- Deadlocked health: pointer at 0x1EEB70, health float at pointer - 0x1CC (same on Catacrom, Sarathos, Kronos); ammo of other weapons not found.
- KH films (nothing built): film sprite corners in the packet template at 0x2A0D88 / 0x2A0D98, texture corner word built at 0x1061F4.
- QUEUED on his word (2026-12-23 evening): "i wantr to work as a full app witout needing tthe iso on my phone": a slim data pack per game, built on
  the PC from his disc (only what the game reads; files beside the app, never in the APK), full disc file stays until a start-to-end run from the
  pack is clean. Measured: Azkaban's disc is 2.14 GB of real files (EYETOY 143 MB, MOVIE 217 MB, AUDIO 768, PACKAGES 778); KH and Deadlocked keep
  their data outside the file list (needs a read trace). No BIOS is used by any of our apps. Phone: 55 GB free.
- NEXT: films detector; loading-page pictures for him; fill-screen for KH, Deadlocked, FFX; frame smoothing measurements (FFX, KH; button delay;
  long heat run, heatab.sh temperature read fixed but unrun); health cheat fight test; FOR-OTHER-AI copies are STALE (azkaban after 20, deadlocked after 31).

### 2026-12-23 12:40 STATE
- Installed: Deadlocked **31** (Max bolts cheat, off by default; Frame smoothing row now on its settings page), Azkaban 19, KH 17, FFX 57.
- CHEAT ADDRESS METHOD THAT WORKS (use it for every game): PC headless run into a card COPY with --save-state (pc-menu-sounds2.ps1 -Extra), two saves
  with different numbers, search both states (game address = file offset - 0x5C4), then --patches "1 <addr> 4 <hex>" from --load-state to see what the
  HUD and the game's own SAVE follow, then a fresh boot with no patch. --frames is an absolute frame number (a loaded state starts at its own frame).
  Deadlocked: bolts 0x171B40 (proven: HUD, save, reload, planet). Presses: 1300:start 2000:cross 2700:cross 3400:cross 4100:cross = in the station at 5100.
  Pause menu: start, down x5, cross = OPTIONS; down x2, cross = SAVE; slot; right; cross = YES.
- His other AI: ps2-android\FOR-OTHER-AI (read-only copy + docs); re-copy a game's files there when they change.
- PC blue screens: Windows' own reports name bindflt (twice) and registry code; Insider build 26300. His to decide; nothing changed.
- OPEN: KH Settings.kt fallback "azkaban.iso" + stale comments; heat (vu1 80 % of a core on the phone, compiled programs cost ~0.1 ms/frame on the PC: sample the thread);
  Deadlocked health/ammo; cheats for Azkaban/FFX; scene skip for three games.


- Installed: Deadlocked 30, Azkaban 19, KH 17, FFX 57. New: ABOUT row "Phone speed now" (`Heat.kt`, bridge `info("heat")`, launcher.html row with a getter so it is read at every draw).
- HEAT: Azkaban's corridor = ~167 % of a core (top -H, one sample: vu1 70, emulation 37, gpu 37). vu1 does NOT spin (futex sleep; PS2_VU_SPIN / PS2_SPIN_US off, no app sets them): do not hunt a wait loop.
  Next: PS2_VU_TIME profile of that corridor on the PC; ADPF performance hints + thermal headroom on the phone, A/B with cool.sh between runs.
- Frame smoothing: the rule's back-off is capped at 4x since builds 29/18/16/56 (with 32x a boot pushed the wait to 960 pictures and a run stayed unsmoothed); not re-measured.

### 2026-12-23 06:30 STATE (newest; read the blocks below too)
- Installed: Deadlocked 28, Azkaban 17, KH 15, FFX 55.
- **Azkaban Picture rate LOCKED at 30** (Settings.kt row "rate"): his saved 60 reached only 35/s in play (slow motion). Test switch still: `--es env OASIS_HP3_60=1`.
- **FRAME SMOOTHING step 1** (all four apps; Settings row "smooth", ON default; OFF sends OASIS_PACE_GATE=0 and no rate hint). Pieces:
  shared runtime `gpu.cpp` (backup `port-probe-originals\gpu.cpp.before-present-gate-20261223`; all under `#if defined(__ANDROID__)`, inert unless an app sets
  `ps2_present_gate`): hook `long long (*ps2_present_gate)(int phase, long long time)` (0 = picture's time on the drawing thread, 2 = keep it until the chip is done?,
  1 = how many ns longer to hold), `post::Pending` / `serve_pending` / `wait_pending` (DEFERRED PRESENT: the submit thread polls without blocking and shows the kept
  picture when the chip's work-done callback has fired and its time has come; 100 ms safety), the drawing thread waits for it before the next surface picture.
  Each app's `native\android_window.cpp` "EVEN PICTURES" block: `pace_due()` (scheduled end of every frame), `present_gate()` (steady-beat rule: keep only after 120
  pictures the same frames apart; 4 off-beat in 64 or a slower beat = stop, next try needs twice as long; hold = self-adjusting 95th percentile). GameActivity:
  `Surface.setFrameRate(60, FIXED_SOURCE)` (`--ef hz N` test switch). Logs: `OASIS_PACE_LOG=1` -> logcat tag OASiSDL "pace:".
  TRIED AND WRONG (do not repeat): even hand-over times alone (no change); blocking wgpuDevicePoll(wait) (halved the rate); the gate without the rate hint (26/s);
  forcing it on in Deadlocked's level (27.5 vs 45.2).
  WHY IT IS FRAGILE: the chip needs most of a 33 ms picture with the compute painter (Azkaban: done 40+ ms after frame end), so there is no room at 60 and little
  at 30. The real cure for smoothness, 60 and 720p..4K is the faster drawing path.
  NEXT for smoothing: measure FFX, and KH/Azkaban in automatic mode; lock the show time to the screen's own ticks (the screen is adaptive: fps 120, vsync tick 240 Hz).
- **PHONE THROTTLE: use `cool.sh` before every game test** (free + thermal 0 + cpu7 scaling_max_freq == cpuinfo_max_freq). Capped runs give wrong speeds
  (Deadlocked 19 instead of 45). Rest the phone between runs; a dozen runs in an hour capped it for 20+ minutes.
- `walk.sh <pkg> <label> "<extras>" <fps script> steps...` plays a list (sec or sec:key) with a picture per step; Azkaban from boot: `86:96 96:96 106:96 118:96 134:22 140`
  = New Game, the three train scenes (A advances), corridor.
- STILL OPEN from his last message: each port played to the end (only openings so far); cutscene skip the game's own way in Azkaban, Deadlocked, FFX;
  cheats there; KH cheats tested in play.

### 2026-12-23 04:30 STATE (newest; read the blocks below too)
- Installed: Deadlocked 27, Azkaban 16, KH 14, FFX 54.
- **Drawing size LOCKED at 1x in every app** (Settings.kt row "scale", later="LOCKED"; apply() sends PS2_SCALE=1 whatever is saved). Reason: his saved 4x
  was the "really bad lag". It comes back only when a faster drawing path holds full speed above 1x. Deadlocked: Full screen always on (row "full").
- **Animated boot films:** `boot-rec.sh <pkg> <name> <sec> "<extras>"` records one muted cold start (phone's screenrecord + GameActivity `--ez syncmark true`
  white flash + native OASIS_AUDIO_REC raw sound kept on the wall clock) -> `boot\<name>-raw.mp4/-audio.raw/-log.txt`; `tools-py\boot-make.py <name> <end s> <loop s>`
  -> `<name>-boot.mp4`, `-wide.jpg`, `-boot.txt`. On the phone: `files/launcher/boot.mp4` (+ `boot.txt` loop_ms and `frame_09999.jpg` for Deadlocked only).
  ALWAYS look at a contact sheet of a recording before using it (notifications with his name appeared 3 times) and delete the raw files after.
  Launcher code: bootFile/startBoot/bootVideo/bootEnd in each TitleActivity/LauncherActivity; page: `V`, `clear()`. No boot.mp4 = the old stills.
  Ends used: dl 55 s loop 26 s; hp3 80 s; kh 33 s; ffx 27.5 s (raw-recording seconds). The films are NOT in the APKs: a reinstall keeps them, a wiped app folder needs them pushed again from D:\oasis-tools\android\boot.
- **Smooth menus:** `patchRows()` in each launcher.html replaces whole-list rebuilds. New rows/pages must go through it.
- **KH cheats:** native `kh_cheats()` (OASIS_KH_INF_HP / OASIS_KH_INF_MP), rows infhp/infmp. Decoded table of the public codes (CodeBreaker v1; decode = x^seed0[cmd], minus seed1[cmd],
  then swap to (lo16<<8)|hi8): munny 32-bit 0x4080AC; trinities byte 0x3F38AB; Sora block bytes 0x3F1C94 level, 95 HP, 96 max HP, 97 MP, 98 max MP, 99 AP, 9A STR, 9B DEF;
  battle words 0x524094 HP, 98 max HP, 9C MP, A0 max MP (fighter 1; fighters 2/3 codes exist too). Stats block and battle words CHECKED in memory; munny/trinities not.
- NOT DONE / NEXT: measure Deadlocked and Azkaban in play now the size is locked (Azkaban also has his rate=60 + edges on); test KH cheats in play; KH munny/stat cheats;
  cheats for Deadlocked/Azkaban (no verified addresses) and more for FFX; Azkaban and KH wide view (their boots and games still 4:3 with black sides); the faster drawing
  path for 720p..4K; cutscene skip in Azkaban/Deadlocked/FFX; hero switcher; Deadlocked's empty prompt box.

### 2026-12-23 02:30 STATE (newest; read the blocks below too)
- Installed: Deadlocked 26, FFX 53, KH 13, Azkaban 15. Runtime library `port-probe\libps2runtime.a` rebuilt (ninja target `ps2runtime`); every app links it,
  so a runtime change means: ninja ps2runtime, then each build-*.sh. **If clang dies with "signal", run ninja again** (random, seen once on gpu.cpp).
- **2D in Full screen = `squeeze_draw` in runtime\src\gs\gpu\gpu.cpp** (comment there has the rules and every measured case). Env: PS2_UI_SQUEEZE=<k>,
  PS2_UI_SQUEEZE_RULE=flat (generic rule; without it r3d::is_hud level 5 = Deadlocked's), PS2_UI_SQUEEZE_LOG=1 (counts per test, in the port's log file
  `/storage/emulated/0/Android/data/<app>/files/quick/logs/ps2run_*.log`: that is where the port's stderr goes on the phone, NOT logcat).
  On: Deadlocked (Full screen), FFX (shape FULL SCREEN). Off: KH (reason in its Settings.kt), Azkaban (no Full screen yet).
- **Deadlocked full screen from boot:** native wide_view sets the game's 16:9 byte 0x171DEB while it is 0 (only with Full screen on).
- **Drawing size above 1x is too slow on this phone by design of the painter** (compute-shader rasteriser): Deadlocked 2x 5/s (menu frames 50-60 ms on the
  submit thread, PS2_GPU_WGPU_TIME), FFX 2x 17.5/s. His 480p..4K modes need the hardware path (runtime hwdraw.cpp, experimental, 1x only) made real: a big job.
- Test tools new today: one-run.sh (one muted measuring run from an auto-save), ffx-menu-shot.sh (FFX at scene 04 with its menu open: CONT="" and
  "--es scene 04"), dl-sq.sh, dl-wgpu.sh, tools-py\imgdis.py (lists code from prepare-dl images), tools-py\isoelf.py (words of a main program from his disc).
- Cheats: KH public codes are CodeBreaker v1 (decoded: munny 32-bit 0x4080AC, trinities byte 0x3F38AB) NOT verified (no state with an openable menu);
  Deadlocked/Azkaban lists are v7+ encrypted. FFX has its Mods-page cheats. Next: a KH state past the opening, then verify by the game's own menu picture.
- Open visual bugs seen in pictures: Deadlocked empty red prompt box in the station (no text; our pack hides the game's text?), thin dotted column at the
  far left edge, radar sits a little left of our label frame; FFX menu cut top/bottom in every shape; KH 2D stretched in Full screen; KH title stretched.

### 23:30 STATE: KH scene skip and Azkaban 60 (newest; read the blocks below too)
- Installed: FFX 49, Azkaban 13, KH 9, Deadlocked 23. Nothing of ours left running.
- **KH scene skip = native `kh_scene_skip` in D:\oasis-kh-android\native\android_window.cpp (comment there has the proof and addresses).** Test: `kh-skip2.sh`
  (waits for the app's log line, START, TRIANGLE, pictures). Next for it: (1) films: find the game's film stop (the patch names GetFmvStatus()==3 and StopFMV;
  addresses not read yet) so START can end a film; (2) a Skip/Continue prompt in the game's own menu style while paused; (3) try later scenes and the ones the
  patch special-cases (cut ids in the 19:20 block); (4) with the row ON nothing else changes: checked only in the opening.
- **Same kind of skip for the other three: not started.** FFX has the port's fast-forward only (he does not want that); Azkaban, Deadlocked: find each game's own.
- **Azkaban 60:** native `hp3_rate` (env OASIS_HP3_60, row "rate"). Check play speed at 60 before calling it good (the patch's author notes it may need more CPU).
- Background test scripts die at the tool's 10-minute limit: keep each queued phone script short, and check `ps -A | grep oasis` on the phone after.

### 22:40 STATE (read with the 22:00 and 20:40 blocks below)
- Installed: FFX 49, Azkaban 11, KH 8, Deadlocked 23. FFX and KH full screen PROVEN by picture (shots\wide-night-sheet.png) with `--ez continue true --ez testfull true`;
  script `wide-night.sh` (its picture-rate line came out empty: fix the timestats grep, use kh-fps.sh's way). Not checked in full screen: menus, text, battles, films.
- port-probe-kh: `ninja ps2game` FAILS on vu1_004.cpp (clang crash in vector-combine, also at -O1 in the parser); libps2game.a was updated with
  `llvm-ar r` for unit_0004/0041/0058 only. Until that crash is understood, change KH units the same way (compile the unit, ar r).
- Deadlocked speed: at 1x the game code itself is 27 ms + vu0 10 ms a frame (so about 40/s, not 60); above 1x the drawing thread is the wall (125 ms). Both are the next speed work.
- KH skip: see CHAT-LOG 22:40. Tools: pc-menu-sounds2.ps1 (-Extra for runner arguments), kh-skippable.patch, PS2_TRACK=addr,len.

### 22:00 READ FIRST: wide picture built into FFX and KH phone code (overnight, his word "keep working over night on every single port")
- **How (both):** the patched places are constants in the main program, which is COMPILED into the app. The generated units carry both values under
  `#if defined(__ANDROID__)` and read a switch the app sets (PC build unchanged; originals in `port-probe-originals\ffx-unit_*.cpp.before-wide`, `kh-unit_*.cpp.before-wide`).
  **If generated\ffx or generated\kh is ever regenerated on the PC, these edits are lost: re-apply (the python is in this session's CHAT-LOG-era commands; the list is below).**
- **FFX** (`oasis_ffx_wide`, env OASIS_FFX_WIDE; Settings row "Screen shape" third choice FULL SCREEN; test `FFXEXTRA="--ez testfull true" bash ffx-play-test.sh 20`):
  unit_0029 after L_001A51A0 (x scale 0.8 -> 0.492308), unit_001D after L_00175A58 (512 -> 832), unit_0006 after L_00119734 (500 -> 936), unit_0058 after
  L_0026052C and L_00261E94 (1.0 -> 0.615 world map, sphere grid); data 0x00311344 y scale written by the app (guarded). Values = patches-ours\SLUS-20312_BB3D833A.pnach.
  KNOWN: FFX's 2D text/menus are stretched in this mode (text call 0x1F22D0, projection 0x3112A0: not done).
- **KH** (`oasis_kh_wide`, env OASIS_KH_WIDE; CONFIG row "Full screen"; test `--ez testfull true`): unit_0004 after L_00110380 (render width 320 -> 520) and after
  L_0011086C (x scale 0.8 -> 0.492308), unit_0041 after L_00207420 (weapon select 2048 -> 1952, OURS by proportion), unit_0058 before L_00262050 (2D matrix
  f24 *= 0.615385, as the 16:9 group's inserted lui/mtc1/mul.s), data 0x0048E550 text-box width 1.0 -> 1.625 (app, guarded). Source of the places: PCSX2 collection
  SLUS-20370_0F6B6315.pnach (nemesis2000, in D:\oasis-ps2's patches.zip); originals read from games\kh\disc\SLUS_203.70 (43A0, 3F4CCCCC, zeros, 4500).
  NOT handled: films ("FMV fix" words 002A0D88 74007000->70007000, 001061F4 lui 1C08->1900 not understood); the 8 later-loaded code images (not in the group).
- **AZKABAN:** the collection has a 16:9 group for SLUS-20926 (0021ACAC 3F80->3F40, 003DB0C4 4348->4458, 00134338 3B08->3B10, data 004C73B0 3EAAAAAB->3FF3AAAB,
  conditional 00129E9C) : not simply proportional, needs study before a 19.5:9 version. **It also has a 60 FPS patch: data 0047B81C 2 -> 1** (his "Azkaban 30 vs 60"): try it.
- **DEADLOCKED Drawing size:** 1x = 39.7 pictures/s, **2x = 5.0** (run scale2, picture shows the level, sharper). 3x/4x: logs\dl-scale-cost.txt. Something
  pathological above 1x on the phone (not a normal cost): find it before offering those sizes. Deadlocked's wide-flag readers in level code (2D places to study):
  527D50 548C04 54AA1C 54AF0C 563EAC 5E3B10 5F6FB4 5FBCB4 60EA64 60EB48 61CD04 61D04C 63011C 654F38 656970 6652F4 6C6328 (flag = byte at settings+0x1DEB).
- His Deadlocked launcher settings were set on his yes to scale 1x, full ON (copy of before: app files/deadlocked-prefs-before-2026-12-22.xml).

### 20:40 READ FIRST: FULL SCREEN FOR EVERY GAME AND EVERY SCREEN (his words: "make each game draw the wider picture so it fills the screen no blur bars";
"all are new ui even before the pre luncher and in game fit the phone full game even the press start even the dreadzone transiton ship scene")
- **Rules he set today:** never zoom a picture to fill (tried, rejected), never stretch, no blurred or coloured side bars: the GAME must draw 19.5:9.
  Launcher boot frames are at true 4:3 with the frame's own edge colour beside them (stop-gap; he dislikes bars): the real fix is frames captured from the
  game once it draws wide (title, press start, menus), then the launcher shows those.
- **Deadlocked, the way that should work (build 21 + phone files):** camera words changed IN MEMORY by the app (`native\android_window.cpp` wide_view:
  table `files/wide-table.txt` = D:\oasis-tools\android\dl-wide-table.txt, 256 words in 16 groups, made by comparing prepare-dl with prepare-dl-fill; a group is
  written only when every word holds one of its two known values; setting off puts them BACK because quick saves carry them) + libraries built from the same
  change (`cross-build-dl-fill4.sh` -> `cross-out-dl-fill4`, 16 libs, on the phone in `files/ee-live-fill` beside copies of the 21 normal ones). ee_live re-checks a
  code window when its hash changes (ee_live.cpp watch_windows), so the changed code is served by the wide libraries. Settings.kt sets PS2_DL_WIDE=1,
  PS2_PICTURE_ASPECT=2.1666667 and the fill folder when the Full screen row is ON. PROVEN (run wide4, build 22): station fills 2340x1080, right proportions, 39.7 pictures/s at 1x, nothing unserved. Test with DLENV="PS2_SCALE=1;PS2_DL_WIDE=1;PS2_PICTURE_ASPECT=2.1666667;PS2_EE_LIVE=/data/user/0/com.oasis.deadlocked/files/ee-live-fill" bash dl-play.sh <name> (test switches now win over saved settings). Phone hit thermal 2 after four runs: one run, then let it cool.
  Still owed there: the game's own 2D (HUD, press start, menus, the ship film) is drawn for 16:9 and is stretched to 19.5:9: needs the 2D scale found in the code.
- **HIS SAVED DEADLOCKED SETTINGS (12:40, his taps): scale 4x, edges on, look sharp, text sharpest, full = 16:9. At those the station ran 4.6 pictures/s (run wide1);
  33/s at 1x this morning.** His "deadlock is laggfing now". Owed: measure each row on/off (features-never-tank-fps) and remove or relabel what cannot hold 60.
  Tests override with DLENV (PS2_SCALE=1 ...) and never change his saved values.
- **FFX, KH, Azkaban wide: NOT started.** Their main code is compiled into the app (libps2game.a), so words changed in memory do nothing: each needs its projection
  values found (FFX's are known from the emulator patch: x scale 0.8 at 001A51CC/D0 + data 00311340, y 00311344, widths 00175A64 / 0011973C) and the game library
  rebuilt with them, or a data-only path. KH/Azkaban: study first.
- **KH skip, first check on his disc (PC, kh-ram-*.bin, RAM at file offset 0):** 0x373BF8 = 2 and 0x386588 = 0x400, 0x2BFD98 = 0x4004E while the opening FILM
  plays (frame 5990); all 0 / 0 / 0xC in free play on the first platform (frames 21490, 23990, picture shots\kh-native\ram-sheet.png). So the status word does
  follow scenes; an in-engine scene (Sora on the beach) is not sampled yet.
- **NEW ASK queued (his words in CHAT-LOG 20:10): hero switcher in every port for every ported hero, with items/abilities/magic/overdrives, beside the game's
  hero or replacing them.** Plan lives in ring-gate\HEROES.md; nothing for the phone ports yet.

### 19:20 READ FIRST: CUTSCENE SKIP = the game's own, by pausing (his words: "like kh2 or 3 ... in the game it self look up dont guess", "not speed up")
- **What it must be:** START during a scene pauses and offers Skip (KH2: StrategyWiki controls page; KH3: pause menu "Skip Cutscene"); choosing it ENDS the scene the game's
  own way, state as if watched. For every port. NOT fast-forward (built, works at ~700 frames/s, switched off for play; test only: `--ez testskip true`, Port.skip).
- **KH1 (US, SLUS-203.70) has its own skip in its code** ("Skip Event" in the pause menu, only when a scene is re-watched; kh-port\PORT.md 209-213).
  Addresses READ FROM A PUBLIC PATCH'S SOURCE (github fniq5/kh-skip-ps2, images/na.inc + kh.asm; used only to learn where things are, our code is our own),
  **NOT YET VERIFIED ON HIS DISC**: wStatus 0x373BF8 (bit 2 = an event is playing, bit 1 = skipping); wEventFlags 0x386588 (bit 1 = this event may be skipped);
  wFlags 0x2BFD98 (0x400 no sound, 0x40 no render while skipping); wGameInput 0x2BFF14, wInput 0x2B6E44; room 0x2B6570 (+4 scene, +8 world); wMenuType 0x2B7558;
  films: a GetFmvStatus function (3 = playing) and StopFMV; the patch leaves the skip at hooks 0x1CCF00, 0x1CE760, 0x1CCF5C and fixes Sora's position after one
  scene (cut 0x4D). Scenes it treats specially: cuts 0xAE 0xAF 0xB3 0xB7 0xB6 0xFD 0xE0 0x0C 0x2D 0xA8 0x10A; final events manual only.
- **Next for KH:** (1) verify: a quick save inside the opening event and one in free play, read 0x373BF8 / 0x386588 in both (states are whole-machine files);
  (2) find the game's own pause-menu "Skip Event" row and its re-watch check in the code (the patch does NOT use that menu on the US disc); (3) let START in an
  event open the game's pause with that row; (4) compare state skipped vs watched. Then the same study for Azkaban, Deadlocked, FFX (FFX has only fast-forward today).
- **Deadlocked build 18:** game-style launcher is the start screen (TitleActivity; Omega = skin 1). 33 pictures/s standing in the station from the auto-save, 4:3 picture.
  Back sound not captured. key.sh knows .TitleActivity. **Launcher tests: take a picture before every confirm (A on CONTINUE's second row starts the game with sound).**

### 18:30 READ FIRST: three launchers have the game's own music; the Kingdom Hearts app exists and boots
- **On his phone now:** FFX build 46, Azkaban build 7, Kingdom Hearts build 3 (`com.oasis.kh`, `D:\oasis-kh-android`, `build-kh.sh N`, `kh-run.sh`, `cross-build-kh.sh` + `cross-push-kh.sh`).
- **How a launcher gets a game's sounds and music (use for Deadlocked next):** `D:\oasis-tools\android\pc-menu-sounds.ps1` = one silent headless PC run writing the sound
  chip's output; `tools-py\wavruns.py A B` lists where a run with presses differs from one without (= each menu sound); `wavdiff.py` cuts one; `wavenv.py` shows the
  music's loudness by second; `wavcut.py` cuts the music. Files go to `<game>-launcher-sounds\` and to the app's `files/launcher/` (move/ok/back/music.wav).
  Measured: Azkaban title at frame ~4600 with his installed exe; KH title at ~1300-1800, back button = circle; FFX's piece runs from the logos (24.6 s) to 91 s.
- **KH on the phone, first start:** logos, title, opening film in 87 s, muted, no presses. Not measured: speed; not confirmed: that the 8 sent libraries (stamp 54f38ec3) are used
  (no log line captured: the port's stderr is not in logcat). Next: one run with PS2_EE_LIVE_VERBOSE to a file, press START/NEW GAME, measure fps, a quick save.
- **Tests of a launcher:** start it with `--ez mute true` (music at volume 0). key.sh and shot.sh know com.oasis.kh.
- **Owed:** Deadlocked's game-style launcher + music; KH and Azkaban full screen; every cheat (all LATER).

### 17:40 HIS CHEAT LIST (pasted AI text + his "and addon are own cheats"): rows are in the launchers as LATER, NONE WORKS YET
Each needs its game studied first (addresses and scripts read from the game and cited; off by default; never the death bits; HP never written for a fallen fighter).
- **FFX:** play as any fiend/boss (in a party slot, with its own scripts); spawn any enemy formation anywhere; zero CTB delay; any aeon for anyone / several at
  once; walk anywhere + camera unhook. OURS: no random battles / battle every step; AP and gil multiplier; free Sphere Grid movement.
- **Deadlocked:** possess enemies/bosses (Vox, Shellshock, Ace); any mod on any gun, stacked; swarm spawner; size/scale; arena walls and timer off.
  OURS (not in a page yet): infinite ammo, bolt multiplier, all weapons at max level.
- **Kingdom Hearts:** play as bosses/party members; Heartless spawner; endless combo; warp to any room; no gravity / glide everywhere.
  OURS (not in a page yet): munny multiplier, all abilities, EXP multiplier.
- **Azkaban:** possess any creature/NPC; random-spell cast; Dementors anywhere; no spell cool-down or knock-back; time-of-day/weather lock.
  OURS: every card and bean; free camera.
- The pasted text says fiend/boss control "already runs in FFX": NOT VERIFIED on the phone build by this session; check the PC port's notes before saying so.

### 16:50 READ FIRST: FFX game-style launcher in the app (build 39 installed, build 40 waiting)
- FFX app: `TitleActivity.kt` + `assets\launcher.html` open first; "skin" 1 hands over to the old `LauncherActivity` (Classic). His phone is on CLASSIC now.
- **Build 40 is built, not installed** (the game was running on his phone): tap flash off, water visibly moving (our own choice: the port's title strip is
  still, measured), the game's OWN menu sounds from `files/launcher/move.wav, ok.wav, back.wav` (already pushed).
- **How a game's own menu sounds are got (use for every port):** two headless PC runs with `PS2_DUMP_AUDIO=<wav>`, same but for the presses; subtract with
  `tools-py\wavdiff.py` (the music cancels exactly). FFX: cursor = confirm (identical), cancel = CIRCLE.
- Rule for every launcher page on his phone: text 130 px inside left/right, 50 px top/bottom; nothing stretched; no tap highlight.
- In the Classic launcher the first A is PLAY: never send A there without a picture first (I started his game by that, unmuted).

### 15:50 READ FIRST: Azkaban's launcher built; Deadlocked + FFX mock-ups sent; KH code built
- **Azkaban app build 5 on the phone has its real launcher** (assets\launcher.html in a WebView + LauncherActivity.kt Bridge; pictures from
  `files/launcher/frame_*.jpg` as data: addresses; that folder must be made with `run-as com.oasis.azkaban mkdir`, and file:// / https do not work).
  Proven by picture (shots\hp3-native\launch6-sheet.png). Continue/New Game not pressed from it yet; LATER rows; stand-in tones.
- **Waiting for his look:** `mockups\deadlocked-prelauncher-mock-v2`, `mockups\ffx-prelauncher-mock-v3` (FFX has the skin switch he asked for:
  FINAL FANTASY X = new, Classic = the launcher of build 38). After his OK: build both the same way as Azkaban's (WebView page + Bridge), keeping the
  old launcher as the second skin.
- **KH:** `port-probe-kh\libps2game.a` built. Next: prepared libraries (it loads 8 code files at 0x00F20000; games\kh\prepare has the images),
  app `D:\oasis-kh-android` copied from the Azkaban app, launcher from `mockups\kh1-prelauncher-mock-v2.html`, his ISO to the phone.

### 15:20 READ FIRST: full screen reverted, mock-ups v2 sent, his newest asks
- **Deadlocked on the phone is back on the 16:9 libraries** (`files/ee-live-fill` renamed `ee-live-fill-off`). The 0.62 -> 0.7556 libraries made the game crawl
  (1.7 pictures a second, his "port froze"): a library function is served only if its words equal memory, and callers of a changed function fall to the
  interpreter too (ee_live.cpp 690-830). Editing prepared images is NOT a way to change level code. Next way: guarded memory write + same-change library, or the
  port's projection. Not re-run after the rename. The "14:40" block below still describes the idea and the measured camera numbers.
- **Launcher mock-ups v2** (he asked: proper mock-ups first, THEN build): `mockups\azkaban-prelauncher-mock-v2.html`, `kh1-prelauncher-mock-v2.html` (+ `-phone` one-file
  copies made by `mockups\inline-frames.py`). Boot screens of the game first, then the launcher. Waiting for his look. Sounds are stand-ins: find each game's
  menu sounds and music on its disc before building.
- **His newest asks, not started:** the game's own boot screens before EVERY launcher in the real apps (Azkaban: EA GAMES, WB; KH; FFX's boot intro, not the film);
  build the launchers after his OK; loading transitions slow (was my libraries; re-measure on the 16:9 set).
- App icons = our PC ports' exe icons (his word): Azkaban done (build 2 installed); KH: `D:\ratchet-port\kh-icon\kh-256.png`.

### 14:40 AZKABAN RUNS ON HIS PHONE (new app com.oasis.azkaban) + full-screen cause found. READ THIS BLOCK FIRST
- **Azkaban phone app, build 1, INSTALLED and PROVEN by picture** (`D:\oasis-tools\android\shots\hp3-native\boot1-sheet.png`, `boot1-sheet2.png`): intro films,
  the game's own title menu, New Game, the train cut-scene with subtitles, Harry in control in the corridor with the HUD. Log clean (no missing code).
  Speed in the corridor: 30.09 pictures a second standing and walking (`hp3-fps.sh`, phone cool, thermal 0). The PC port's notes say 60: WHY 30 IS NOT KNOWN YET
  (so exact it looks paced, not slow; do not guess: compare the port's own speed line / PC at the same spot). Films show smaller than the menu (not compared with the PC yet).
- How it is made (same recipe as Deadlocked): code `D:\oasis-hp3-android` (package com.oasis.azkaban, library liboasishp3.so), game code
  `D:\oasis-tools\android\port-probe-hp3\libps2game.a` built from `generated\hp3c` (the version his PC shortcut runs: 101 VU1 programs) with `-ffp-contract=off`,
  runtime from port-probe. Build: `build-hp3.sh N`. Run test: `hp3-run.sh <name> <sec...>`, speed `hp3-fps.sh`. key.sh / shot.sh accept the Azkaban app.
  His own disc image was copied to the phone: `Android/data/com.oasis.azkaban/files/azkaban.iso` (2.29 GB); card `azkaban-card.ps2` (made by the game at its first save).
  Azkaban loads no code from the disc, so no prepared libraries are needed (PS2_EE_LIVE points at an empty folder + interpret-missing as a net).
- NOT DONE for Azkaban: its real launcher (now a plain TEST LAUNCHER stand-in; design = `mockups\azkaban-prelauncher-mock-v1.html`, waiting for his look), an icon
  (none set: nothing of the game goes into the APK), full screen (it shows 4:3 in the middle), the Deadlocked-only parts of android_window.cpp left in (inert), saves/cheats pages.
- **KH1 for the phone:** `port-probe-kh` configured only (add `-ffp-contract=off`, build `ps2game`). KH loads 8 code files into one window 0x00F20000: it needs
  prepared libraries like Deadlocked (state-image.py -> prepare -> cross-build). Mock-up: `mockups\kh1-prelauncher-mock-v1.html`.
- **Deadlocked FULL SCREEN, cause measured:** the game's wide mode scales the camera's VERTICAL slope (matrix Y 13850 at 4:3, 18470 at 16:9, 22510 with my 1.625),
  so my first change ZOOMED (right proportions, less height), it never stretched the 3D. Fix in `prepare-dl-fill` (see its WHAT-THIS-IS.txt): the default field of view
  0.62 -> 0.755625 at 8 sites a level (126 in all) so the height is 16:9's again and the width is new view. Libraries rebuilt (`logs\cross-build-dl-fill2.log`);
  see the next lines of CHAT-LOG for whether they are on the phone and proven. The game's own 2D (map, prompt box) is still stretched to the wide shape: separate work.
- Grey sky: not seen in build 15's six turn pictures (`shots\dl-native\sky8n-sheet.png`); still unproven either way. New suspect: Deadlocked's static game code
  (port-probe-dl) was never built with `-ffp-contract=off`.
- Build 15 (Deadlocked): interpret-missing switch with the corrected condition; test quick-save key 194 (BUTTON_7, only with teststick). Own tools new today:
  `tools-py\mdis.py` (MIPS lister on a state file), `tools-java\Sheet.java` (PNG pictures onto one sheet).
- PHONE HEAT RULE (after Windows kept pinging him): one test run, then let it cool; check `dumpsys thermalservice | grep -m1 'Thermal Status'` first; never loop runs.

### 12:30 Deadlocked phone app: builds 11-13 (full screen, wide UI, menu rows). READ THIS BLOCK FIRST
- **Installed: build 13** (if the 12:30 test went through; else 12). Code `D:\oasis-deadlocked-android`.
- **Full screen (his ask):** the picture now covers all 2340x1080. HOW: launcher Video row "Full screen" (Settings.kt) sets
  `PS2_PICTURE_ASPECT=2.1666667` (new off-by-default switch in the SHARED `runtime\src\gs\gpu\gpu.cpp` `picture_aspect()`, backup
  `port-probe-originals\gpu.cpp.before-picture-aspect`) and `PS2_EE_LIVE=files/ee-live-fill` (16 level libraries built from
  `D:\oasis-tools\android\prepare-dl-fill`: the camera divisor words at 0x546BDC-style sites 0x3FAAAAAA -> 0x3FD00000, + 4 shared copies).
  **NOT RIGHT YET: the picture is only STRETCHED from 16:9** (fill1-level.png vs earlier: same things at the same edges). The divisor
  change did not widen the view; the PC memory test of it proved nothing (the PC runs compiled code, a changed word in memory is not run).
  NEXT: find what the drawn projection really uses (candidates measured 16:9 vs 4:3: 0x2300E4/0x23FF14 = 18.036, 0x23FFF4 = 46.13;
  other code with the 4:3 constant: 0x3EDD20, 0x3EE17C, 0x4F2BA8, 0x562FC4), then rebuild the fill libraries.
- **Our pages/HUD across the whole screen** (android_window.cpp `page_overlay`): composed 16:9, then widened without stretching: HUD
  groups move out to the edges at columns where the layer is empty; a full page keeps its middle and its edge columns run to the sides.
  Build 12 proved the HUD move but stretched one health-bar segment (seam inside the bar): build 13 only uses empty columns. Check by picture.
- **In-game video rows** (his "the new video game settings dont work"): the rows only ask, the PC window answers once a frame, the
  phone window never did. Build 13: `menu_requests()` in android_window.cpp (text filter, fullscreen note, keys note, quit, and
  scale/look/text written to `files/game/menu-video.txt`, which Settings.kt adopts before the next start). RAY TRACING row = "NOT ON PHONE",
  FULLSCREEN = "ALWAYS" (`#if __ANDROID__` in shared reignited_menu.cpp / reignited.cpp `apply_rt`; backups `*.before-android-*`).
  NOT TESTED YET row by row.
- **Grey sky:** phone only. With `PS2_VU0_PARK_COMPILED=0` four turn pictures had no grey (sky6); with it on, grey again (fill1 turn3).
  Suspect: the phone's NEON stand-in for the exact vector maths (`port-shim\dl_vu_exact_arm.hpp`). A/B ready: game code built with the
  earlier plain version in `port-probe-dl-scalar\libps2game.a` (not yet linked into an app or run).
- Other new switches: `PS2_NO_VU_THREAD=1` (test), dl-run.sh refuses when a game is in front unless `DL_MINE=1`, test stick keys 188-193.
- **His list of 12:10-12:20 (not started):** texture + UI upscale for his OLED screen; resolution choices named 480p/720p/1080p/2K/4K;
  smooth edges; no tearing; frame smoothing; text missing in the pop-up help box; KH1 and Azkaban to Android; each launcher in its own
  game's UI style with that game's own UI sounds and music.

**10:00: Deadlocked phone BUILD 8 installed and seen running: OMEGA pages + HUD LIVE on the phone** (fix: the PC's page_overlay step added to native\android_window.cpp; pictures mockups\phone-deadlocked-OMEGA-*-build8.png). Tests can turn the camera (--ez teststick true, keys BUTTON_1..6 = 188..193). OPEN, in order: (1) grey sky blocks while turning = PHONE-ONLY (PC clean, shots\dl-native\pc-sky-sheet.png; fused multiply-add ruled out); next = hash test of the non-Intel VU stand-ins in vu_ops.hpp, PC against phone; (2) empty "Enter Planetary Transport" prompt box (check the PC with the pack first); (3) full-screen fit past 16:9 + its pre-launcher setting: nothing built, the PC has no wider mode; (4) "missing code at 0x0054AC20" when run with PS2_VU0_PARK_COMPILED=0 (menu piece not in use at that moment); (5) save date a day ahead (12.23.26) on the phone's card copy; (6) fair speed number on a cool phone. Details: CHAT-LOG 09:35-10:00.

**09:25: OPEN BUGS, Deadlocked phone (see CHAT-LOG 09:25):** (a) HIS: part of the skybox turns grey when the camera moves (station); (b) with the Omega pack present the HUD is half drawn (old parts hidden, new not composed) and the picture is 16:9; (c) dl-run.sh must not force-stop a game he started (fix before the next test); (d) NEON maths speed still unmeasured on a cool phone. The game may still be running in his hands: check focus and ASK before closing.

**09:20: DEADLOCKED PLAYS INTO DREADZONE STATION ON THE PHONE (build 6 installed).** Tools: `dl-play.sh <name>` (title -> his save -> station, pictures, fps), `dl-fps.sh [sec] [label]` (Android timestats of our layer), `pc-dl-probe2.ps1 -Frames n -MoreText "--press 3600:start ..."` + `state-image.py` (cut a code piece the PC translates live out of a PC state; ONE --save-state per run; the probe uses TEST-card-copy.ps2). Pieces so far: 003F1000_boot, 00548B00_menu. Speed: menus 60; station 41-46 (cool phone, slow maths, PARK on); NEON exact maths installed but its speed unmeasured (phone hot: `dumpsys thermalservice` said 3; WAIT for status 0-1 before any speed test, and never run long CPU tests on the phone before one). Next: (1) cool A/B of the NEON build; (2) study VU0 program 664FEB8FE27F9E39 (46 % of the game thread; PC notes prof13/prof26 in vu_ops.hpp); (3) run with the Omega UI pack now in game\glowup-ui and look; reignited.ini is NOT on the phone (PS2_REIGNITED_FILE unset: where the phone build looks for it is not checked); (4) widescreen/full-screen picture; (5) scene selector row; (6) walk, shoot, enter a planet: each new 'no translated code' stop = another piece.

**08:50: DEADLOCKED BOOTS TO ITS TITLE AND PLAYS ITS DEMO ON THE PHONE (build 5, boot5).** Next, in his order: fps number (log/measure), press START and reach a planet (each new stop = add address to an image's .entries, cross-build-dl.sh, cross-push-dl.sh), full-screen picture clear of camera hole and home bar (widescreen switch + cutout), scene selector row, glowup-ui pack + reignited.ini onto the phone, the remaining menus of the 106.

**08:45: HIS LIST FOR THE DEADLOCKED PHONE PORT (and every port):** beatable start to end, proven through our own scene selector; our Omega Edition UI (all menus, the 106 finished) and every PC mod working in the phone port; the picture filling the phone screen around the camera hole and home bar; high fps, no lag. Icon = the Omega icon we made (done, build 5). STATE OF THE BOOT: loader + core run; at frame 10 the game calls 0x0045CB88 = a BOOT-TIME code piece at 0x3F1000..0x548B00 that is none of the 17 prepared level images (the PC translated it while running). It is cut out of a PC state (pc-dl-probe.ps1 runs his PC exe headless/muted in the scratch folder pc-dl-probe with COPIES; state-image.py makes bin/ptr/entries) as prepare-dl\003F1000_boot. First cut 0x3C5A00.. included its data and was not used by the phone (runner rule: a library is ruled out when more than a tenth of its words differ from memory). Test extra: `--es env "PS2_EE_LIVE_VERBOSE=1"` makes the phone's log say why a library does not serve an address.

**08:25: FFX build 38 INSTALLED** (gold bar with the X badge on the LEFT = his choice D; page window stays while rows scroll; card backup at every start, in GameActivity). **Deadlocked: loader + core run on the phone (10 frames), stops at the first level image until all 18 libraries are built and sent** (cross-build-dl.sh -> cross-push-dl.sh -> dl-run.sh; prepare-dl = his 17 images + 00800000_loader made from disc\SCUS_974.65 (one segment at 0x800000, entry 0x800008); cross-game-dl and the phone's game folder both hold hooks.txt, scene.txt, entries.txt). The phone has NO compiler: any code not in a library stops the game, the log names the address (quick/logs on the phone): add it to that image's .entries (or make its image) and rebuild. To try after the plain boot works: PS2_VU0_PARK_COMPILED=1 as on the PC (the phone build has 27 VU0 and 235 VU1 programs compiled in). Known flaw: after such a stop the port crashes in its 'ps2 gpu' thread while closing (signal 11, app_process64+0x4D83A4): not looked at yet. FFX achievements + progress meter: see FFX-APP-PLAN.md items 14, 15.

**08:12: DEADLOCKED PHONE APP (com.oasis.deadlocked, "Ratchet: Deadlocked"), state.** Project D:\oasis-deadlocked-android; build `env -u MSYS_NO_PATHCONV bash /d/oasis-tools/android/build-dl.sh <n>` (log logs\dl-app-<n>.log). Native: its own android_window.cpp (no ffxmenu/gore), game code D:\oasis-tools\android\port-probe-dl\libps2game.a (generated\deadlocked + force-included port-shim\dl_vu_exact_arm.hpp: the AVX2-only vx_*/exact:: helpers by the runtime's reference fp::mul/fp::add; shared tree untouched), runtime port-probe\libps2runtime.a (FFX's, same sources). LAUNCHER: its own, built to mockups\deadlocked-prelauncher-mock-v1.html (DreadZone palette of ratchet\GLOWUP-UI.md 3e, cut-corner frames, same outer shape as FFX's); picture mockups\phone-deadlocked-prelauncher-PLAY-build3.png. Stand-ins that are OURS: font (Android condensed bold), menu tones, plain orange icon, no emblem; CONTINUE shows only the date (Deadlocked's save fields not read yet). Settings.kt: scale/look/edges/text/nis/sound/autosave only; NOT set: PS2_VU0_PARK_COMPILED (PC sets it; to be measured on the phone), PS2_REIGNITED_FILE (no Reignited look on the phone yet), widescreen. ON THE PHONE ($F=/storage/emulated/0/Android/data/com.oasis.deadlocked/files): deadlocked.iso (copy of his image from Documents\New folder (3), 4.36 GB), game/hooks.txt + game/scene.txt (the PC's), deadlocked-card.ps2 (a COPY of his PC card games\deadlocked\deadlocked.ps2). CODE LIBRARIES: cross-build-dl.sh (FFX's cross-pc runner is game-neutral: ee_live.cpp 1492; stamp 01f32636 = Deadlocked's SCUS_974.65 + its hooks.txt + phone flags) -> cross-out-dl; cross-push-dl.sh sends them to files/ee-live. The phone prints its own stamp at start: must equal 01f32636d7fbb8fa. FIRST RUN: dl-run.sh <name> <seconds...> (muted, pictures, no presses). TRAP: `adb push` needs MSYS_NO_PATHCONV=1 and a Windows local path; with conversion on, the phone path is rewritten and the file lands nowhere (lost 90 s).

**08:00: FFX build 36 INSTALLED (launcher: one gold header + faint logo mark, full screen, fixed help bar; picture mockups\phone-ffx-prelauncher-PLAY-fullscreen-build36.png).** OPEN with him: what "flip the logo around" means (asked). QUEUE, his words today, in order: (1) **Deadlocked's own phone app** ("yers build deadlock"): project D:\oasis-deadlocked-android = raw copy of the FFX project (package/names/launcher NOT changed yet; launcher must follow mockups\deadlocked-prelauncher-mock-v1.html); game code for arm64 in D:\oasis-tools\android\port-probe-dl (`-DPS2_GENERATED=generated/deadlocked`, CMAKE_CXX_FLAGS force-includes port-shim\dl_vu_exact_arm.hpp: stand-ins by fp::mul/fp::add for the AVX2-only vx_*/exact:: helpers; log logs\port-probe-dl2.log); still to do: link an app library (no ffxmenu/gore), 17 code images of games\deadlocked\prepare cross-built as FFX's (cross-build.sh with Deadlocked's disc/SCUS_974.65), VU1 programs (PC uses vu1-live compiled DLLs; the phone has no compiler: measure the interpreter first), his ISO (Desktop\Ratchet - Deadlocked (USA) (En,Fr,Es).iso) copied into the new app's folder, key.sh/shot.sh taught the new package. (2) FFX progress meter (% complete) on CONTINUE: needs the story-progress value's address and its end value, from the game, not guessed. (3) FFX Steam achievements: list from his own Steam install's files, a page in the pre-launcher, in-game pop-ups; each unlock rule needs its own address. (4) later: KH1 and Azkaban apps, OpenGOAL on Android (not studied).

**07:55: BUILD 31 INSTALLED (he is awake, testing by hand, has the launcher open).** PLAY page: the game's own logo (`LauncherActivity.logo()`: cut x22..222 y252..388 from `game\title.png` = texture a0818dc28d950ab8 dumped from his disc on the phone; square pixels on his word 'stretched'; dark ground kept, edges fade) and CONTINUE with heads, play time, gil + a Location / Saved line (`Card.state`: time u32 0x31639C, place u16 0x3162EE, name list in the state's memory at 0xA6CD04, FFX letter codes; all cited in Card.kt). Proven by picture mockups\phone-ffx-prelauncher-PLAY-logo-place-time-build31.png. NOT checked: SAVES page of builds 28+. `game\title.png` must be written through run-as (a shell-owned file is not readable by the app). **Each port gets its OWN launcher in that game's art style (his word): Deadlocked mock-up v1 = mockups\deadlocked-prelauncher-mock-v1.html, sent, not built; wait for his word on it.** Asked for, not started: native Android apps of Deadlocked, KH1, Azkaban; whether OpenGOAL can go to Android (not studied).

**07:38: BUILD 28 INSTALLED; PLAY page proven by picture (mockups\phone-ffx-prelauncher-PLAY-heads-gil-build28.png: Tidus's head, 300 GIL, date on CONTINUE). Its SAVES page not looked at.** His word: heads and gil on the PLAY page, away from the save list. Done in code: `LauncherActivity` PLAY page CONTINUE row shows the party's faces and gil of the newest quick save (`Card.state(file)`: state file is "PS2STATE", version 10, game memory address A at file 0x5C4 + A; checked on the PC version's four scene states: gil 300/300/300/94011, party 0,1,4 / 0,1,4 / 0,2 / 0,2,1,3,6,5,4); SAVES page rows are play time + COPY OUT again (party named in the help line). APK: `D:\oasis-ffx-android\app\build\outputs\apk\debug\app-debug.apk` (07:31). NEXT: when adb sees the phone and he is not in our app, install, look at the PLAY page by picture. build-ffx.sh must run with MSYS_NO_PATHCONV UNSET (`env -u MSYS_NO_PATHCONV`), any value breaks it.
- **01:41 build 27 installed. NEW AND PROVEN ON THE PHONE:**
  - **Casual play from NEW GAME, 6 minutes hands-off (tools: `D:\oasis-tools\android\ffx-play-test.sh`):** reached Tidus's houseboat, no "missing code", timed auto-saves fired every 3 minutes (frames 10797 and 21594 exactly 180 s apart = 60.0 fps), battery 31 C. D-pad walking, talking (A) and FFX's own menu work.
  - **The game's own LOAD GAME reads the memory card on the phone** (a COPY of the PC port's test card, games\ffx\ffx.ps2, put there as files\ffx-TEST-card.ps2 because the phone had no card file at all): the list shows "Tidus, Ruins - Hall, 0:31", loading it lands in the Baaj ruins and plays (an area never run on the phone before).
  - **NOT PROVEN: saving at a save sphere on the phone.** Six scripted tries (standing on / beside the Baaj sphere, short and long A presses) never opened the save screen. Not known whether it is my scripted positioning or a fault; the PC port made this very save at a sphere on 2026-12-06. NEXT: try it on the PC runner with the same state, then by his own hand. Until then his progress on the phone is held by the quick saves (auto every 3 min, on leaving, View+R3, "Save now" row).
  - **His idea (01:3x): "make all the icon head in the save menu show in the pre luncher how many people are active". DONE, build 27, SAVES page:** each save on the card is a row with play time, the party's faces (the three who fight bright, the rest dimmed), gil, and A = copy the save out as plain files (files\saves\<folder>\, checked: 3 files, sizes equal the PC reading).
    - `Card.kt` (read only): the PS2 card file system + `info()`; every offset and how it was established is in its comments (header 0x40; play time 0x10; gil 0x14; party list 20 bytes at file 0x3D98 = memory 0x31A038, checked against Macalania's memory 0,2,1,3,6,5,4 = the menu's order there).
    - **The faces are the game's own**: texture 79e5140b75c5982d (256x128, eight 64x64) that the port itself wrote out on the phone while FFX's load screen was up (test switch `--ez texdump true` on GameActivity = the port's PS2_TEX_DUMP into files\texdump). It sits at files\game\faces.png in the app's folder, NOT in the APK. Reinstalling the app keeps it; a wiped app folder needs it made again the same way. Face 7 (goggles) is unidentified and only shown if a save lists number 7.
    - Seven-face layout was pictured with `cross-ref\TEST-card-seven-faces.ps2` (the same card with only the party bytes changed, for the launcher picture; the real card was put back, 8,650,752 bytes).
    - My first card reader CRASHED the launcher on the SAVES page (wrong page-size rule; 8,650,752 divides by both 512 and 528). Fixed from the card's own cluster count; a bad card can no longer stop the launcher (try/catch + bounds).
  - **In-game wording for the phone (build 23+, `#ifdef __ANDROID__` in ffxmenu.cpp):** the second entry is "Video" (was NVIDIA), help lines reworded, Fullscreen and Ray tracing rows removed there. BUILT, NOT YET LOOKED AT ON THE PHONE.
  - Quick saves pile up during a run (44 MB each, 37 after tonight's tests) and are trimmed to 5 only when the pre-launcher starts a game: trim during play is still to do.
- **01:19 build 22 installed (the times on the two blocks below were written a few minutes ahead of the PC clock). PROVEN ON THE PHONE:**
  - **ALL 536 CODE LIBRARIES BUILT ON THE PC (0 failed, 10.5 minutes) AND LOADED BY THE PHONE:** "[ee-live] loaded 536 translated code windows from 536 files" (172 MB in the app's internal files/ee-live). **The Zanarkand scene now runs past frame 56112 where it stopped** (45 s, no "missing code"; scene02-past.png shows the Sinscale fight starting). Re-run after ANY change to the runtime's translator, its embedded headers or the game code: the stamp changes and the phone then ignores (and deletes) the old libraries: `bash cross-build.sh D:/ratchet-sources/ps2-native-recomp/games/ffx/prepare D:/oasis-tools/android/cross-out` then `bash cross-push.sh` (clear cross-send\sent first).
  - **CHEATS IN THE GAME'S OWN MENU (phone build only, `#ifdef __ANDROID__` in host\ffxmenu\ffxmenu.cpp; backup port-probe-originals\ffxmenu.cpp.before-phone-cheats-20261222):** Mods page rows Full health, Give gil, Give levels, Save now. Sources of every address are in the comment there; CHECKED FIRST against the Macalania scene file (7 members' HP/MP/S.LVL + gil equal the menu's numbers). On the phone: Give gil 94011 -> 194011 and Give levels +10 each, both seen in FFX's menu (cheat-4-menu.png); Full health in the boss fight: Tidus 390 -> 520, Auron 717 -> 1030 = their max (cheat-5-health-battle.png). Battle MP is NOT filled (its offset in the fighter record is not known: not guessed). A fallen fighter is never touched.
  - NOT TRIED: Save now row, cutscene skip, gore/ragdolls/wounds on the phone, the Give rows a second time (the marker stays on Give: press left, then right again).
  - Help line of the Mods entry still says "Settings for this PC port" (PC wording).
- **01:20 build 21 installed. PROVEN ON THE PHONE BY PICTURE (shots\ffx-native, copies in mockups\phone-ffx-NATIVE-*):**
  - FFX's own main menu at Macalania Woods (scene 04, whole party) with **Mods** and NVIDIA above Sphere Grid; the **Mods page** opens: Gore, Ragdolls, Wounds, Cutscene skip, Cheat Scene I-IV, Go to scene (scene04-menu.png, scene04-mods.png).
  - **IN-GAME SCENE SELECTOR:** picked III + Go -> log "[ffxmenu] scene select: Boss fight", the boss battle on screen (scene-ingame-go.png).
  - **SAVE MID-BATTLE AND CONTINUE:** inside the battle's Bushido list, left the game -> "[state] quick save ...f071383.state"; closed the app; CONTINUE -> "[state] loaded frame 71383", the same list on screen (battle-2-continued.png).
  - The phone LOADS the PC-built code libraries: "[ee-live] loaded 202 translated code windows from 202 files" (202 of 536 sent so far; D:\oasis-tools\android\cross-push.sh sends the new ones). Scene 04 and the boss fight ran on them; scene 02 still stopped at 0x01B00840 until its image is built.
  - Pre-launcher SAVES page: GO TO A SCENE list (files\game\scenes\NN-name.state), starts the game at the scene. Not pictured yet.
  - key.sh: game presses are now `--duration 100` (a --longpress let FFX's menu cursor auto-repeat 5 rows).
  - NOT DONE / NOT TESTED: gore/ragdoll/wound rows switched on (never tried on the phone), cutscene skip in use, timed auto-save firing, his real controller, sound by ear.
- **01:10 THE BLOCKER FOR PLAYING PAST THE OPENING, FOUND AND BEING FIXED: FFX loads each area's own code at 0x01B00000; the PC translates it while playing with a compiler (runtime\src\ee_live.cpp), the phone has no compiler, so the game STOPPED ("[ee] halted: missing code at 0x01B00840", 18 s into the Zanarkand scene).**
  - The runner loads ready libraries from its cache folder even with no compiler (ee_live.cpp start()), if their stamp equals its own. So they are BUILT ON THE PC for the phone: `D:\oasis-tools\android\cross-build.sh <images> <out>` runs our own PC build of the runner (`D:\oasis-tools\android\cross-pc`, RINGGATE off, never anyone's play exe) in its build-everything mode (PS2_EE_LIVE_PREPARE_ONLY) with the NDK's clang++.
  - SHARED RUNTIME EDIT (additive, nothing changes unless set; backup port-probe-originals\ee_live.cpp.before-cross-20261222): PS2_EE_LIVE_TARGET_FLAGS (the target runner's flags, so the stamp is the target's), PS2_EE_LIVE_TARGET_ARGS (--target=..., not in the stamp), PS2_EE_LIVE_SAY_STAMP (logs the stamp). PROVEN: phone and PC both say stamp 77af0827e6b6a952; a 2-image trial built arm64 ELF files.
  - Files come out named .dll (the PC's name for a library): rename to .so when copying. On the phone they go in the app's INTERNAL folder files/ee-live (/data/user/0/com.oasis.ffx/files/ee-live, set by PS2_EE_LIVE in Settings.apply): Android will not load code from shared storage.
  - RUNNING NOW (background): all 536 images of games\ffx\prepare -> D:\oasis-tools\android\cross-out, log logs\cross-full.txt (33 built in the first 3 minutes). THEN: tar, push, start at scene 02, expect "loaded N translated code windows" and play past frame 56112. Areas whose code is not among the 536 will still stop the game: the game's log names the address; add its image to prepare and build again.
  - MY FIRST IDEA WAS REFUSED BY THE APP'S SAFETY CHECK (a phone program asking the PC to compile over the cable = a way to run code on the PC). Not built; do not build it.
- **01:00 build 20 installed:** the PC port's IN-GAME FFX MENU is in the phone build (host\ffxmenu + host\gore added to native\CMakeLists.txt, started from android_window.cpp run_window; log "[ffxmenu] Mods and NVIDIA entries ready"): his Mods page above Sphere Grid with Cutscene skip and the scene selector. NOT SEEN ON SCREEN YET (the game stopped before a menu could open: see above). Scenes: the PC's 4 state files copied to files\game\scenes; they LOAD on the phone ("[state] quick load ...02-zanarkand.state (frame 55000)"), so PC states work on the phone. Test start at a scene: `am start -n com.oasis.ffx/.GameActivity --ez mute true --es scene 02`.
  - NVIDIA row on FFX's title screen: OFF on the phone (PS2_FFX_TITLE_ROW=0; his word: those settings live in the pre-launcher). Reflex and ray tracing cannot exist on the phone (NVIDIA card + Direct3D 12 only); sharpening (NIS), drawing size, look, edges, text are already rows on the pre-launcher's VIDEO page. The in-game NVIDIA page still lists a Ray tracing row: NOT tried on the phone.
  - Controller: triggers read from their axes (LTRIGGER/BRAKE, RTRIGGER/GAS -> L2/R2), D-pad hat kept apart from key presses; OUR SHORTCUT View + right-stick press = save this moment. None of it tested with his pad yet.
  - HIS REPORT "lighting, parts of Tidus are dark": compared one frame only. Phone shots\ffx-native\scene02-tidus.png against the PC's software picture of the same scene D:\oasis-tools\android\cross-ref\pc-56040.png: his overalls are near black in both, the PC a little lighter. NOT SETTLED; needs the same frame on both and the scene he saw it in (he did not say which).
  - Memory card study and the Home glitch look-up are in FFX-APP-PLAN.md items 6 and 8.
- **00:47 FFX APP build 17 installed. THE LIST OF EVERYTHING HE ASKED FOR IS IN `ps2-android\FFX-APP-PLAN.md` (read it first).** New since 00:32:
  - **FF7's REAL FONT AND HAND** (his copy's menu_us.lgp: LGP archive = 16-byte head, 27-byte entries (20 name, u32 offset), each file 20 name + u32 length; .tex = 0xEC header (u32 words [12] palettes, [13] colours/palette, [15] w, [16] h), BGRA palettes, 8-bit pixels; sizes add up exactly). Font = usfont_a_h + usfont_b_h side by side (512x256, 24x24 cells, 21 per row from the space; ink index 3 = face, 1 = shadow), widths measured per cell; hand = btl_win_b_h palette 1, x 192..231, y 16..39. On the phone in files\ff7-ui (font.png, font-widths.txt, hand.png); drawn by Ff7Text in app\...\Ff7.kt (falls back to Android's font if the files are missing). Letter gap 1 px and space 7 px are OURS (the game's spacing table is in its exe, not read). Decoder kept: scratchpad\tex2png.py.
  - **MODS PAGE** (see plan item 2). CAUSE FOUND ON THE WAY: files\game had been made by my adb shell, so the app could not list or write it and the port silently found no mods; the folder is now the app's own. key.sh: in the launcher presses are single taps (a held press auto-repeats to the end of the list).
  - **AUTO-SAVE + CONTINUE** (plan item 3): android_window.cpp asks ps2::quick_request(save) every N s of play (SAVES page: off/1/3/5/10 min, default 3 = ours) and when the game screen leaves the front; args get `--quick-dir files\quick`; CONTINUE = `--load-state newest`. The port then keeps its logs in files\quick\logs and states in files\quick\states. Settings.tidy keeps 5 quick saves / 3 runs / 10 logs.
  - **FIRST SPEED NUMBER: 3294 frames in 55 s of the opening scene = 59.9 a second (the game's full speed), muted, native drawing size.** Only that scene; no battle or big area measured.
  - NOT TESTED: second on/off press right after the first on the Mods page (the cursor's return to the list), touch, auto-save's timed path (only the save-on-leaving was seen), any of it by ear.
- **00:32 FFX APP build 10 installed: PRE-LAUNCHER IN FF7's MENU STYLE** (his word: "yes ff7 style lunacher lol for ffx game"). Picture: mockups\phone-ffx-prelauncher-FF7-STYLE.png. Black screen, blue windows with a pale grey rim, bold white text, cyan values, a pointing hand on the cursor row; help window on top. Left open on his phone (he was adjusting its volume: his volume slider is in the picture).
  - CHECKED on the phone: opens, cursor moves with the controller, a SoundPool and a MediaPlayer were created for the app (FF7 sounds + title music loading), no errors in logcat. By ear: his to say.
  - FROM MEMORY, TO REPLACE WITH THE REAL THING: window corner colours (0,88,176 / 0,0,80 / 0,0,128 / 0,0,32), the hand (a font glyph "☛" now) and the font (Android's condensed bold now). FF7's real hand, font and window rim are textures in his copy (the obb's menu files): read them from there next, loaded at run time like the sounds.
- **00:30 FFX APP build 9 installed: THE PRE-LAUNCHER USES HIS OWN FF7's MENU SOUNDS AND TITLE MUSIC** (his words: "i want actully sound effect not cheap sounds ... use ff7"; "we use ff7 menu song and then sound effect in are luncher ... it still ffx port"; he bought Square's Android FF7, package com.square_enix.android_googleplay.FFVII 1.1.1). NOTHING of FF7 is inside our APK: the files sit in our app's folder on HIS phone and the launcher loads them at run time (LauncherActivity: files\nav-sounds\nav_{move,ok,no,back}.wav else our own tones in res\raw; files\music\menu.ogg played looping by MediaPlayer at 60 % while the launcher is in front; SOUND page: Menu sounds ON/OFF, Menu music ON/OFF).
  - WHERE THEY CAME FROM (measured, read only): his FF7 data pack `Android/obb/com.square_enix.android_googleplay.FFVII/main.1101...obb` is a zip (374 files) = the PC version's files. `assets/ff7_1.02/data/sound/audio.fmt` (54,668 bytes) + `audio.dat` (71.7 MB): fmt records are 74 bytes (42 when length 0): u32 length, u32 offset, 16 bytes, then a WAVEFORMATEX at +24 (MS ADPCM tag 2, mono, 44100 Hz, block 0x800 region, 7 coefficient pairs at +46); walking it lands exactly on the file's end (750 records, 724 with sound). Sounds 1..4 decoded with our own MS ADPCM decoder to 16-bit PCM: #1 129 ms -> nav_move, #2 386 ms -> nav_ok, #3 353 ms low buzz -> nav_no, #4 62 ms -> nav_back. WHICH NUMBER IS CURSOR/CONFIRM/CANCEL IS FROM MEMORY OF FF7's SOUND LIST, NOT VERIFIED: he judges by ear; swap files if wrong. Music: `music_2/pre.akb` (4,195,636 bytes): "AKB " header, an Ogg Vorbis stream (44.1 kHz) starts at byte 204; header words read 7,556,752 / 2,165,669 / 6,841,280 (looks like sample count, loop start, loop end: NOT confirmed, and the loop points are NOT used yet: the whole file loops).
  - Temporary PC copies: audio.dat and pre.akb deleted; audio.fmt, the 4 WAVs and menu.ogg remain in this session's scratchpad\ff7 (his own files, personal use).
  - NOT TESTED: I did not open the launcher after installing (he was using the phone: FF7 itself was in front). Whether the sounds and music play, and how they sound, is his to try. To put the files back after a wipe: push to /data/local/tmp, then `cat file | run-as com.oasis.ffx sh -c 'cat > <files>/...'` (a glob under run-as cannot see /data/local/tmp).
- **00:27 FFX APP build 7 installed: OUR OWN MENU SOUNDS in the pre-launcher** (his word: "make are own sounds in that style"). Four WAVs made by us from plain tones (script inline in this note's history: sine + 2 overtones, 3 ms attack, exponential fade): res\raw\nav_move (1760 Hz 45 ms), nav_ok (1319 then 1976 Hz), nav_back (988 falling to 740 Hz), nav_no (low double buzz). Played with SoundPool on focus move / A / B / a LATER row; SOUND page has "Menu sounds ON/OFF". CHECKED: builds, installs, SoundPool player created, no errors in logcat while navigating. NOT CHECKED: how they sound (I cannot hear the phone) - he judges by ear.
  - He owns FF7 on Android (Square's own Play Store release, downloading 00:27). OPTION, only on his word: read its menu sounds from HIS installed copy (read only, loaded from a file at run time, never put inside our APK). Not started; needs a study of where that app keeps them.
- **00:25 FFX APP: PRE-LAUNCHER BUILT (build 6, installed, opens first; picture mockups\phone-ffx-prelauncher-BUILT.png).** HIS WORDS: this app is ONLY "FINAL FANTASY X" (no OASiS on it, "as if the devs dropped it on Android"), FFX's own menu style, icon = FFX's own from his Steam copy (read from FFX.exe, D:\oasis-ffx-android\icon\ffx-steam-256.png; it carries the small "HD Remaster" line). Files: app\...\LauncherActivity.kt (pages PLAY, VIDEO, SOUND, SAVES, MODS, CHEATS, CONTROLS, ABOUT; help bar on top; D-pad + A, touch), Settings.kt (every row, its choices, and where it goes: PS2_SCALE, PS2_SHARP_2D, PS2_NIS env; Port.look = look*2+edges; --widescreen), GameActivity now in its own process ":game". Card is copied to card-backups (newest 5) before every start. key.sh now also accepts the LauncherActivity. Mock-ups: mockups\ffx-prelauncher-mock-v1.html (first, OASiS style) and -v2.html (FFX style, MUSIC tab).
  - TESTED: opens, pages switch with the D-pad, pictures. NOT TESTED: each video setting's effect in the game, PLAY into the game from the launcher, touch. Rows marked LATER do nothing yet (mods folder, cheats, gore, quick saves, full screen 19.5:9, card import).
  - HIS NEXT ASKS (not built): (1) MUSIC PLAYER in the launcher playing the game's title/menu music: must be read from HIS disc image at run time (nothing of the game in the APK); find where the disc keeps it, never guess. (2) FF7's menu cursor/confirm sounds for the launcher's own navigation: those are FF7's files; only from a copy of FF7 he owns (none found in his Steam folder at 00:25: only FFX/X-2 and FF XII) - ask him where his FF7 is; never download. (3) "going nuts on the features", his phone only.
- **00:14 FFX RUNS ON HIS PHONE AS A NATIVE APP (our own PC port, no emulator): FIRST BOOT, PICTURE PROVEN.** App `com.oasis.ffx` ("OASiS FFX (TEST)"), project **`D:\oasis-ffx-android`** (native\android_window.cpp = OUR phone window: picture via WindowTarget::Android, sound via AAudio, pad from Kotlin, stall reporter; native\CMakeLists.txt links host\main.cpp UNCHANGED (`-Dmain=ps2_main -DPS2_WINDOW`), crash.cpp, switch_file.cpp + port-probe's libps2game.a, libps2runtime.a + wgpu-native; app\ = Kotlin GameActivity + Port.kt, no permissions but WAKE_LOCK). Build: **`bash /d/oasis-tools/android/build-ffx.sh <n>`** (ninja, strip to jniLibs, Gradle; do NOT have MSYS_NO_PATHCONV=1 exported when calling it). Library 39.6 MB stripped. Picture: ps2-android\mockups\phone-ffx-NATIVE-first-boot.png (opening scene, credits text, 4:3 with bars at 2340x1080).
  - The port's own log on the phone (Android/data/com.oasis.ffx/files/logs\ps2run_*.log): disc read (13 files), ELF from disc, "79 VU1 programs compiled in", **[gpu] Adreno 840 on Vulkan, 9 shaders compiled in 361 ms, presenting with Mailbox**, memory card new (a TEST card of its own, never his saves), game's sound driver loading waves, frames counting. Threads while running: emulation 67 %, vu1 56 %, gpu 22 % of one core each; phone 31 C.
  - THREE THINGS IT TOOK (causes, in order): (1) the disc image moved in from the emulator app's folder was owned by that app: fopen errno 13. The app made its own copy (`run-as com.oasis.ffx cp`, 6 s for 4.5 GB); the emulator's test copy is back in its place. BOTH test copies are mine to remove later (2 x 4.5 GB on his phone, tell him). (2) black screen, game thread at 0 CPU: our first run_window slept where the PC's window thread DRAWS; the stall stacks showed "ps2 emulation" waiting in ps2::gs::state inside ps2::boot. Fixed: the thread calls `ps2::render_pending(true, none, []{}, 8.0)` / `ps2::wait_render_work(4)` as window.cpp 2446-2452. (3) Android gives another process's stacks only to root: the stall reporter in android_window.cpp signals each "ps2*" thread to log its own stack (library+offset; symbolize with llvm-addr2line on D:\oasis-ffx-android\build\liboasisffx.so).
  - NOT DONE / NOT MEASURED: speed (no fps number yet), sound by ear (run muted), controller in the game, full screen (bars now), pause/resume, how far it plays ("no C++ compiler: code the build does not have stops the game" = the PC's live translation is not on the phone, so any game code not in the build will stop it), the FFX Mods menu/gore (PS2_RINGGATE-only on PC), ARM fast paths, his saves (never touched).
- **HIS NEW ASK (00:1x): "a pre launcher phase before starting the ffx port so i can change setting that only be changed on restart".** = a start screen in the FFX app, before the game boots, with the settings that need a restart (picture size/full screen, graphics options, sound, which disc image/memory card), then PLAY. To build next, in our mock-up style. Not started.
- **HERO LINK FOLLOWS TIDUS FRAME BY FRAME: PROVEN.** `ps2-android\tools\hero_follow.py 12` while key.sh walked him left, down, right: **720 samples over 720 game frames (100 % caught, 60 a second)**, position (x, height, z) at 0x311310: start 96.72 87.27 -2.18, end 101.32 88.30 -3.87, walked 32.8 units, moved on 127 frames (the height changed with him: +4 is the height). Log: D:\oasis-tools\android\logs\hero-follow.txt. NEXT: his facing and animation (same scan method while turning), then the PC side that draws a TEST character at that position (target: s&box), then the screen-edge hand-over.
- **HERO LINK: TIDUS'S FIELD POSITION FOUND BY MEASUREMENT (FFX SLUS-20312, new game, his houseboat, room word 0x3162E0 = 0x170).** Tool: `ps2-android\tools\hero_scan.py <keyA> <keyB>` (3 snapshots of the game's 32 MB through the read-only link, 2.0 s each; hero walked left 4 held presses, right 8, by key.sh). 2,006 floats moved there-and-back; the one triple that sits at a FIXED address in the game's own data: **x at 0x311310, z at 0x311318** (103.768 -> 115.145 -> 96.719 and -7.047 -> -11.894 -> -2.180; +4 between them is the height, to confirm). The same pair is copied at 0x4D8100, 0x562720, 0x570FD0, 0x5E3960.., 0x687660.. (heap: addresses may move per room). **0x562818 (the old "most likely" in ffx-ps2\LEARNED.md) is NOT him: it is another moving vector (camera-like), wild during cutscenes.** LEARNED.md also said "0x311318 is not him (z always 0)": that reading was of one word; with 0x311310 beside it, it is his x/z pair. STILL TO CONFIRM: by picture over a longer walk, in a second room, and which copy is the actor itself (needed later for anything beyond reading).
- **Guard worked for real:** hero-probe2 ended itself with "STOPPED: he has the phone" at round 66 (our game was not the front activity at that check). He then said he had his earbuds in and heard nothing: the test game is muted (told him).
- **NATIVE FFX APP, THE HOST PLAN (read in host\main.cpp, window.hpp, window.cpp; replaces "model on web.cpp"):** main.cpp talks to its window through only THREE functions (host\window.hpp): `open_window(bool fullscreen)`, `run_window(const std::function<int()>& emulate)`, `poll_input()`. main.cpp itself already has non-Windows branches and takes everything by arguments (disc image path, `--game-dir`, `--memcard`, `--window`). So on the phone: **compile main.cpp unchanged (`-DPS2_WINDOW -Dmain=ps2_main`) and write ONE new file of ours, `android_window.cpp`, with those three functions**, called from a JNI entry on a thread. What run_window does on the PC (window.cpp 2364-2440) and ours must too: `ps2::init_graphics()`; `ps2::attach_window(target)` (kind Android, surface = ANativeWindow, width/height); `ps2::g_options.on_vblank` = { `ps2::post_present()`; pace to the frame time; }; `ps2::start_render_thread()`; `ps2::start_vu_thread()` + a thread running `ps2::run_vu_thread`; the game on a `ps2::host::BigStackThread` (64 MB stack) running `emulate()`; a loop that polls input until done. Sound: `ps2::set_audio_sink(fn)` (PC: SDL queue, window.cpp ~2226-2248) -> AAudio. Pad: `ps2::set_pad_buttons(bits, port)` + `set_pad_axis(0..3 = rx, ry, lx, ly)` (window.cpp 869-873) from the Kotlin side as our emulator app does. Surface size change: `ps2::resize_window(w, h)`. To check when writing: which other symbols main.cpp needs under PS2_WINDOW (keymap/quickmenu/stretch are SDL code: stub or leave out), pause/resume (surface destroyed), where the game dir and memory card live in app storage.
- **TEST PRESSES MUST BE HELD: key.sh now sends `input gamepad keyevent --longpress`.** A plain tap of A on NEW GAME did nothing (twice; Start tap too); the held A started the game (room word 0x3162E0 went to 0x84 = 132). Hero run 3 restarted from inside the new game: logs\hero-probe2.txt.
- **RUNTIME WITH ITS REAL GRAPHICS PATH BUILDS FOR THE PHONE** (`-DPS2_WGPU_DIR=D:/oasis-tools/android/wgpu-android/x`, 76 steps, 0 failed; logs\port-probe-build4.log). Not run on the phone.
- **Design notes for the phone<->PC link when it leaves the cable (from a second pasted AI text, 00:0x; material, his decision still open):** reconnect by itself after a dropped signal; keep the last few state ticks so a hiccup never throws the game to a title screen; the PC is the source of truth and the phone pulls the latest snapshot when it returns. All three fit our link (it is request/reply and stateless already). Still needs HIS yes to internet permission + a tunnel he installs.
- **HIS IDEA (23:5x, his words): "if i built it right i could make my mods cross world pc and phone even through 5g ... that's why it works when i am not even at home and as long as my pc is on".** (With a pasted AI text proposing Tailscale/WireGuard and small state packets, not video: material, not orders.) FACTS: our hero link already sends state, not video (a few words per read), so the design fits. Over the cable it needs nothing. Over Wi-Fi or 5G it needs two things that are HIS to decide: (1) the INTERNET permission in our app (left out on purpose so far), (2) a private tunnel between phone and PC that he installs and signs into himself (an account + installs on both: never done by the AI). Until he says yes to both, the link stays cable-only. Not started.
- **RUNTIME EDIT FOR THE PHONE SCREEN (additive, Android-only code):** `Kind { ..., Metal, Android }` in runtime\src\gs\gpu\gpu.hpp and runtime\include\ps2\system.hpp (new value LAST, old numbers unchanged), and an `#elif defined(__ANDROID__)` branch in gpu.cpp attach_surface() (WGPUSurfaceSourceAndroidNativeWindow, window = target.surface). Originals: D:\oasis-tools\android\port-probe-originals. Note for the PC port sessions left in the shared notes folder (android-port-runtime-edits.md). PC builds not rebuilt by me.
- **~00:30 (PC clock 23:45) NATIVE FFX APP, STEP 2 DONE: ALL OF FFX'S OWN GAME CODE BUILDS FOR THE PHONE.** `ninja ps2game` in D:\oasis-tools\android\port-probe with `-DPS2_GENERATED=D:/ratchet-sources/ps2-native-recomp/generated/ffx`: 287 files, 0 errors, `libps2game.a` 318 MB (unstripped static library; the app will be far smaller). Log: logs\port-probe-ffx.log.
  - **Graphics library for the phone DOWNLOADED (told him):** wgpu-native **v29.0.1.1** `wgpu-android-aarch64-release.zip` (16,070,672 bytes) from the project's official GitHub release, the same version as the PC ports'; SHA-256 721741f1...bdd573 = the publisher's digest on the release page; headers identical to the PC copy apart from line endings. In `D:\oasis-tools\android\wgpu-android\x` (include, lib\libwgpu_native.a + .so). **Windows Defender scan could NOT be run from my shell (MpCmdRun hr 0x80004005; Get-MpComputerStatus reports antivirus and real-time protection as False from here: either my shell cannot see it or it is off; HIS setting, told him, not touched).**
  - **CHOSEN PATH for the host (mine, "choose the best path"): no SDL on the phone.** Our own small Android host modelled on host\web.cpp (its own main: set_audio_sink, register_generated_code/vu, init_graphics, attach_window, load_elf, boot, run, set_pad_buttons): a Kotlin activity + JNI like our emulator app's (SurfaceView -> ANativeWindow, the pad code we already have, AAudio for sound). Fewer outside parts, nothing else to compile from outside. Needs in the runtime, additive and inside `#ifdef __ANDROID__` only: a WindowTarget kind for ANativeWindow (include\ps2\system.hpp struct WindowTarget: X11, Wayland, Canvas, Win32, Metal today) and its surface in gs\gpu\gpu.cpp. THE PC PORTS' SESSIONS OWN THOSE FILES: make the edit additive, tell them in the shared notes, rebuild nothing of theirs.
- **TEST PRESSES: `adb shell input keyevent` is IGNORED by our game screen (GameActivity.dispatchKeyEvent takes only gamepad/dpad/joystick sources). key.sh now sends `input gamepad keyevent`: proven (Start opened FFX's title; B backed out of the memory-card screen without loading).** That is why hero-probe run 2 sat in the opening credits (log kept: logs\hero-probe-run2-intro-only.txt; 0x562818 changes wildly during the attract demo, so it proves nothing there). Run 3 = hero-probe2.sh (NEW GAME, read 0x562818 before/after 6 D-pad taps), log logs\hero-probe2.txt.
- SEEN IN PASSING: with full screen on (it was on in his saved settings during these runs: his own choice, not changed by me), FFX's title, memory-card screen and credits text are stretched wide, as expected until the FFX 2D fix.
- **00:10 NATIVE FFX APP, STEP 1 DONE: THE WHOLE RUNTIME BUILDS FOR THE PHONE (89 of 89 files, 0 errors; D:\oasis-tools\android\port-probe\libps2runtime.a, 117 MB).** The two failures were one cause: `<x86intrin.h>` for `__rdtsc()` (profiler clocks in lag.cpp and gs\gpu\r3d.cpp). Fix WITHOUT touching the PC tree: `D:\oasis-tools\android\port-shim\x86intrin.h` (same name -> CLOCK_MONOTONIC ns), on the include path of the Android build only (`-DCMAKE_CXX_FLAGS=-ID:/oasis-tools/android/port-shim`). Not run on the phone yet.
  - **HOST SURVEY (one light read-only helper; its report is a pointer list, check each line before relying on it):** the boot path (host\main.cpp, window.cpp, keymap, quickmenu, stretch, crash, switch_file, big_stack_thread.hpp) already has non-Windows branches. Windows-only and to leave out: profile_win.cpp, guest*.cpp/hpp, ringgate\* (feed, audio, pine). CMake: game code = static lib `ps2game` from `-DPS2_GENERATED=<folder>` (line ~663), exe `ps2run` (line ~693), SDL files added when SDL2 is found (733-736); `PS2_RINGGATE` is WIN32-only and is what pulls in gore.cpp and ffxmenu.cpp (so the FFX Mods menu needs its own switch on Android); web build has its own main (host\web.cpp), a small model of the boot sequence.
  - **What Android still needs (from the survey):** (a) CMake: a shared library instead of an exe, no `pthread`/`dl` link names on Android (line ~280), Android SDL2 + wgpu-native arm64, host tools (eerecomp...) not cross-built; (b) main.cpp: SDL_main entry, arguments and paths from the app; (c) window.cpp `attach_gpu()` (~line 203) has no Android case, plus runtime `WindowTarget::Kind` (include\ps2\system.hpp ~141) and gs\gpu\gpu.cpp ~6505-6525 need an ANativeWindow surface; full screen; pause/resume with surface loss (no SDL_APP_* handling exists); (d) a Gradle/APK shell with SDLActivity. Gamepad path (SDL game controller, hot-plug) is already there.
- **THE DIRECTION NOW (his words 2026-12-21 ~23:55): "we are now making native port of each game we made and building launcher to access them all at once instead using a ps2 emulator".** Each game we have ported from source becomes its own Android app (FFX first: the runtime trial build below), and ONE LAUNCHER opens them all: our OASiS PS2 app's library is that launcher (it already lists his games; a game with a native app installed opens the app, any other opens in the emulator core). The emulator is kept for games with no port (Jak, Tak) unless he says otherwise. The hero link and full-screen work on the emulator stay valid for those.
- **23:55 MY MISTAKE, TOLD TO HIM: hero-probe.sh kept sending button presses (A, D-pad up/right, every ~10 s from 23:31 to 23:35) and took screenshots while HE was using another app on the phone (he had picked it up).** A screenshot showed his app, not ours; the pictures are deleted. The run also lost all its readings (python path given as /c/... with MSYS_NO_PATHCONV=1: use C:/...). **RULE NOW IN CODE: tests press buttons ONLY through `D:\oasis-tools\android\key.sh` and take pictures ONLY through `shot.sh`; both refuse unless our own app is in front (exit 3 = he has the phone, stop sending).** Scripts still holding raw `input keyevent` / `screencap` must be moved to them before use (ab-*.sh take none; pace.sh and hero-probe.sh are moved). Hero position 0x562818 is still UNCONFIRMED.
- **23:50 NATIVE ANDROID PORT, FIRST PROOF (his direction; "keep working over night no stopping"): OUR PORTS' RUNTIME ALMOST COMPILES FOR THE PHONE AS IT IS.** Trial build of `ps2runtime` (D:\ratchet-sources\ps2-native-recomp, the shared runtime of the FFX and Deadlocked PC ports) with the Android NDK 29, arm64-v8a, android-29, Release, in its own folder `D:\oasis-tools\android\port-probe` (nothing of the PC build touched; logs\port-probe-configure.log, port-probe-build.log): configure OK; **87 of 89 files compiled; the 2 that failed are `runtime/src/lag.cpp` and `runtime/src/gs/gpu/r3d.cpp`, both only because they include the x86 header immintrin.h without a guard** (r3d is the ray tracer he wants left out on the phone anyway). The other x86 fast paths are already behind `#if defined(__SSE4_1__)` with plain fallbacks (the project also builds for the web).
  - Facts: runtime draws through **wgpu-native v29.0.1.1** (scripts\fetch_win_cross.sh; only the Windows library is in third_party) and uses **SDL2**; 21 of the files include Windows headers, the ones checked are inside `#ifdef _WIN32`; FFX's recompiled code is `generated\ffx`, 287 files, 39 MB of C++.
  - STILL TO DO for a real FFX app, in order: (1) guard the two includes (in a COPY or behind `#if`, the PC build must stay byte-identical); (2) fetch wgpu-native's android-aarch64 build (same version, official release, scan, tell him) and an SDL2 for Android; (3) compile `generated\ffx` and the host (host\main.cpp, window.cpp have Windows parts: crash.cpp, profile_win.cpp, ringgate\*) for arm64; (4) an APK shell (SDL's Android activity) + where the game's files come from (his own disc image on the phone, read by the runtime); (5) first boot on the phone, then speed: no ARM fast paths exist yet (SSE ones fall back to plain code). Nothing of the game goes into anything shared.
- **23:35 THE HERO LINK WORKS (build 27 INSTALLED), his ask "start the hero feature i wanted for the emulator".** Step one of phone -> PC heroes: the PC reads the running game's memory live over the cable.
  - Phone side: oasis_bridge.cpp "THE HERO LINK": a thread on the abstract local socket `oasis-ps2-link`, READ ONLY (the protocol has no write), only uid 2000 (adb shell) or the app may connect. Why not the core's PINE: it opens a TCP socket, which needs the INTERNET permission the app does not have (EnablePINE on: nothing listened).
  - PC side: `ps2-android\tools\oasis_link.py` (status / read / rate; class Link with read, floats, status). First: `adb forward tcp:28012 localabstract:oasis-ps2-link`.
  - PROVEN on FFX in its opening 3D scene: status = running, frames counting, disc CRC BB3D833A; 00311340 = 0.8, 0.93333; projection at 003112A0 read (fx 819.2, fy 955.7, centre 2048/2048: matches ffx-ps2\LEARNED.md); **600 reads of 32 words: median 0.43 ms, slowest 4.73 ms** = fast enough to read a hero every frame.
  - NEXT for heroes: (1) pick the first hero and read its position/pose every frame (FFX: Tidus's record; addresses are in ffx-ps2\LEARNED.md); (2) a PC window that shows that position moving (test character first, says TEST); (3) the screen-edge hand-over; target world on the PC is s&box. Writing (health only) is a later, separate, checked request.
- **HIS NEW DIRECTION (23:3x, his words): "make an actually android port instead of making a ps2 port ... like how did for the source code in pc into exe but for android ... it might be better to make actually apps for them instead of emulator"; "they did with gtav ... dusklight twilight princess has an android port and is also on my phone so we can learn from those ... each get their own apk in android instead of emulating".** NOT STARTED. Facts read so far: our PC ports (FFX, Deadlocked) are his disc recompiled to C++ on the shared runtime D:\ratchet-sources\ps2-native-recomp (MIT); it uses SDL2 for window/input and a GPU path with .wgsl shaders in runtime\src\gs\gpu, and its CMake already has an EMSCRIPTEN branch, so it was written to be portable. To verify before promising: which GPU library the runtime links and whether it has an Android build; whether our host code (menus, hooks) has Windows-only parts; build size/time with the NDK. Rule stays: the package never holds game code or assets if shared; on HIS phone only, built from HIS disc. The emulator app stays for every game that has no port.
- **23:20 JAK'S STRETCHED TEXT FIXED in full screen (build 26 INSTALLED), his ask "fix the stretched text".** The game shrinks its 2D for 16:9 through `*video-parms*` (video.gc set-aspect-ratio): relative-x-scale at **002A40F0**, its reciprocal at **002A4100**, `*font-default-matrix*` x at **002B0D70** (found with the new read-only search). Our Jak patch holds them at 0.615385 / 1.625 / 0.615385. Checked by picture: "PRESS START" is 595 px wide, the same as in 16:9 (it was 710), centred. Not looked at: in-game HUD (hud.gc uses the same two floats, so it should follow; its per-aspect position tables in set-hud-aspect-ratio are still the 16:9 ones), pause/progress menu, subtitles.
  - TEST TOOL: `--es find "hexA,hexB,gap;..."` (Core.find, READ ONLY): addresses where word A is followed within gap words by B (B=0: A alone), max 48 hits, logged with every STATS line.
- **FFX's stretched text NOT fixed. CORRECTION (his words 23:2x: "we made own ffx port didnt we ... check are history before assume"): we DO have our own FFX port (projects\ffx-ps2, PS2Recomp of his disc, source + tools\Mips.java disassembler, ElfCallers, FindRef), and its notes name the menu's own text call 0x1F22D0 (ffx-ps2\HANDOFF.md line 101) and the projection at 0x3112A0 (LEARNED.md). START THERE for the 2D fix; I had only grepped for a few words and wrongly told him there was no source.** What is needed: find how FFX turns 2D positions into screen positions (a 2D scale/offset or the function that builds sprite vertices), then scale x about the screen centre by 0.615385 in full screen (0.75 in 16:9). Leads to try with peek/find: the floats around 00311330 (1.0, 16770000, 1.0, 65536, x 0.8, y 0.9333, 16770000, 512.0), and callers of the code at 001A51B0.
- **23:05 FFX FULL SCREEN 19.5:9 WORKS TOO (build 24 INSTALLED; both patch files unpack from the app).** `patches-ours\SLUS-20312_BB3D833A.pnach` group "Widescreen 19.5:9": game's own values read by peek (x scale 0.8 at 001A51CC/D0 and data 00311340, y 0.93333 at 00311344, widths 512.0 at 00175A64 and 500.0 at 0011973C, world map / sphere grid 1.0 at 00260538 / 00261E94); ours = x scales times (4/3)/(19.5/9) = 0.615385, y as the 16:9 group (0.87083), widths 832 and 936. Checked in the opening scene: edge to edge, Tidus identical shape, 600/600 frames 0 late. Picture: mockups\phone-ffx-fullscreen-19.5x9.png.
  - **OPEN, FFX:** (1) 2D text and HUD are stretched 1.625x (the patch widens only the 3D view): needs FFX's 2D draw scale found and fixed; (2) the two widths' PURPOSE was not read from code, they are scaled in the 16:9 group's proportion: look for missing objects at the screen edges in play; (3) not looked at: field with painted backgrounds, battles, menus, world map, sphere grid, FMV (4:3 video will be stretched or barred); (4) flicker check.
- **22:55 FULL SCREEN 19.5:9 WORKS ON JAK (build 23 INSTALLED), his ask "make sure the game fit the entire phone screen it still has black bars" + "no flicker either".**
  - Setting: Settings row **WIDE PICTURE** = `[Patches] Enable` = "" (off, HIS VALUE, untouched) / "Widescreen 16:9" (community group in patches.zip) / "Widescreen 19.5:9" (OURS). The old WIDESCREEN row (EnableWideScreenPatches) is gone; the key stays false.
  - OUR PATCH FILES: `D:\oasis-ps2\patches-ours\<serial>_<crc>.pnach`, packed into the APK as assets/patches and unpacked to <data>/patches by Core.unpackResources. **The core PREFERS a disk pnach over the same game's file in patches.zip (Patch.cpp EnumeratePnachFiles), so each of ours must also carry that game's zip groups** (Jak's does).
  - JAK (SCUS-97124, CRC 1B3976AB): update-math-camera is at 002AEFD4 (fp), constant pool 002AF6D8.. (0.5625 at 2AF740, 0.75 at 2AF744, 0.5 at 2AF750, -0.5 at 2AF6FC = depth half-range, NOT a HUD value). Ours replaces the aspect branch (2AF014..2AF034) with x = A*tan(0.5 fov), y = R*x, A = 1.625, R = 9/19.5: exact at every fov. The community 16:9 patch changes the 0.5 in tan() (right only at fov 64 deg) and that 0.5 is used again at 2AF3F4. Disassembly dumps: D:\oasis-tools\android\logs\jak-umc-*.txt. Checked: title scene fills 2340 px edge to edge, logo same size as in 16:9, 600/600 frames 0 late. Picture: mockups\phone-jak-fullscreen-19.5x9.png.
  - **NOT DONE for Jak:** its 2D text/HUD is stretched 1.22x (the game thinks 16:9); gameplay, menus, cutscenes not looked at in full screen; flicker not checked (needs a still scene and a burst of pictures; No-Interlacing group exists in the patch file, not enabled).
  - **FFX full screen NOT built:** needs the same study (its 16:9 patch: code words at 001A51CC/D0, 0011973C, 00175A64, y-fov float 00311344, world map 00260538, sphere grid 00261E94).
  - TEST TOOL: `--es peek "hexaddr,words;..."` logs PS2 memory words with every STATS line (Core.peek, READ ONLY, max 256 words each, debug builds only).
- **FAST DISC test INVALID (22:45):** ab-fastdisc.sh's marker "EE thread over 35 %" fired at 2 s, 34 s and 54 s in different runs: not a usable load-time marker. Needs a real one (a game memory value via peek, or a frame count to a fixed scene). His FAST DISC setting left as he has it (off).
- PC: asked the app to keep the PC awake (idle sleep only). Windows Update restarts are his setting: told him to pause updates himself.
- **22:40 REAL PACING NUMBERS (pacing recorder, pace.sh, OpenGL, his 3x, muted, 10 s windows, thermal 0): BOTH GAMES ARE HEALTHY.** Jak 80 s: 600/600 emulated frames per window, 0 late after loading (longest gap 17-22 ms), presents every 18-24 ms, EE 50-63 %, GS 75-79 % of a core. FFX 130 s to the opening 3D scene (Tidus, credits): 600/600 emulated frames, 0 late from t=60 s on (longest gap 16.9-18.5 ms), EE 37-44 %, GS 15-28 %; pictures arrive 33.3 ms apart = the game's own 30 pictures a second (unchanged ones are skipped), which is what the old "worst frame" number misread. Late frames appear only in the first 10-50 s (boot, loading). So there is NO measured stutter in emulation; 60 Hz / ADPF stay test flags only, not made permanent (nothing to fix with them). If he still sees FFX judder, the remaining candidates are a 30-picture game on a 120 Hz screen or a specific scene: ask him WHERE.
- **USB drop:** after he moved to another PC port the same tests ran without a drop; pace.sh now takes pictures only with SHOTS=1 (untested whether pictures were the cause).
- **WIDESCREEN PROVEN BY PICTURE, build 21 INSTALLED (Settings row WIDESCREEN, default OFF = his setting untouched):** `EmuCore|EnableWideScreenPatches|true` for one run: Jak title screen fills 1920 of 2340 px (true 16:9), logo round, 60 fps 0 late; FFX opening: Tidus identical proportions, more scene each side, 0 late. FFX's 2D credit text IS stretched about 1.32x (715 px -> 945 px wide): its patch widens the 3D view only. Pictures: mockups\phone-jak-widescreen-16x9.png, phone-ffx-4x3.png, phone-ffx-widescreen-16x9.png. NEXT for the picture: 19.5:9 full width = rescale the patches' own values (Jak zoom 0x3f1f3b64 at 002AF750 and hud fix; FFX fov words) and tell the core a custom aspect; FFX HUD/text un-stretch; check menus, battles, FMVs (FMVs are 4:3 video).
- **22:30 PHONE KEEPS DROPPING OFF USB (twice: 22:17 and 22:26, each about a minute into a pace.sh run on Jak; Windows then shows the phone as not present at all, so it is the USB link, not authorisation; cause NOT known).** The eight 55 s FFX runs before (no screenshots) never dropped; pace.sh takes a 1.4 MB screenshot every 10 s: unproven lead, test without screenshots next. He ticked "Always allow" for this PC. Still no pacing numbers. Jak is left running muted on the phone again.
- **Build 21 built, NOT installed, NOT tested:** Settings row WIDESCREEN = EmuCore/EnableWideScreenPatches (the core's own switch; Patch.cpp enables the game's "Widescreen 16:9" group and, with AspectRatio on Auto, gsaspectratio=16:9 sets the picture shape; VMManager.cpp:5089 only forces it off in "emulation only" release flags). Test first with `--es set "EmuCore|EnableWideScreenPatches|true"` on Jak, by picture.
- **AetherSX2 on his phone (v1.5-4248, he offered it 22:2x as a reference, READ ONLY):** data in /storage/emulated/0/Android/data/xyz.aethersx2.android/files: bios, cheats, cheats_ni, cheats_ws, covers, games, gamesettings, inputprofiles, logs, memcards, snaps, sstates, textures, videos, playtime.dat. To read: logs (settings it ran his games with), covers naming, gamesettings. Idea from his paste: same game in both apps as a comparison (their numbers are measured differently).
- **CORRECTION (22:15): "FFX drops a frame every 2 s" was a FALSE ALARM.** worst_ms is PerformanceMetrics::GetMaximumFrameTime = time between frames SHOWN (OnFrameShown), and SkipDuplicateFrames=true (default, in our ini) skips unchanged pictures; FFX's first minute is logos. The OpenGL/Vulkan, 60 Hz and ADPF runs prove nothing about stutter. What they DID prove: every run was OpenGL (stats now carry GSGetCurrentRenderAPI); `--ef hz 60` (Surface.setFrameRate, FIXED_SOURCE) switches the screen 120 -> 60; `--ez adpf true` opens an ADPF session (logcat: createHintSession ... 16666667); EE 18-26 %, GS 7-18 %, GPU 2-4 % of capacity, speed 100 %, thermal 0. Results file: D:\oasis-tools\android\logs\ab-pacing-*.txt.
- **PACING RECORDER built and installed (build 20):** oasis_bridge.cpp PaceClock: `tick` in Host::PumpMessagesOnCPUThread (once per emulated frame via VMManager PollInputOnCPUThread), `present` in Host::BeginPresentFrame; stats[11..16] = longest gap, count, count over 25 ms for each; STATS log line carries tick_max/ticks/tick_late/pres_max/pres/pres_late. Script D:\oasis-tools\android\pace.sh <label> <seconds> <game> prints a line per 10 s and saves a picture per window (D:\oasis-tools\android\shots\pace-<label>). **NO NUMBERS YET: the phone's USB connection dropped at 22:17 mid-run (adb devices empty); `adb logcat -d` then hangs forever, so every adb call in a script needs `timeout`.** Jak was left running muted on his phone with the screen kept on: he must close it.
- His words 22:1x: "make sure during testing my screen never turns off": GameActivity already holds FLAG_KEEP_SCREEN_ON and the test flag turns the screen on; nothing to add. "keep working over night".
- WIDESCREEN FACTS (patches.zip, read 22:20): Jak SCUS-97124 has "Widescreen 16:9" by ElHecht (7 patch lines, gsaspectratio=16:9) + "No-Interlacing"; FFX SLUS-20312 has "Widescreen 16:9" by nemesis2000 (7 patch lines incl. an x-fov float, world map and sphere grid parts). Neither is switched on in our app (how the core enables a patch section per game is not read yet: EnableWideScreenPatches is deleted/migrated at Pcsx2Config.cpp:2490). 19.5:9 would need the same values rescaled: to be derived from these patches' own numbers, then checked by picture. Plan agreed with him: three honest modes (game's own / true 16:9 / full width that shows more, never a stretch called widescreen), Jak first, then FFX; sharper-picture options one at a time, each measured.
- IDEAS from his pastes, NOT started: per-game profiles, compatibility recorder (boots/sound/perf per game, local), safe experiment mode, Portal tab, developer lab panel.
- **OpenGL vs Vulkan, FFX, back to back (22:02 phone time, script D:\oasis-tools\android\ab-renderer.sh; 4 runs of 50 s from boot, muted, his 3x sharpness):** OPENGL mean 16.76 / 16.71 ms, worst 67.1 / 35.1; "VULKAN" mean 16.90 / 16.83 ms, worst 67.0 / 50.6. In BOTH, about 21 of 22 two-second samples held a frame over 25 ms. Thermal status 0 throughout. NO DIFFERENCE between the two = the renderer is not the cause of FFX's stutter. CAVEAT: not proven that Renderer=14 really ran on Vulkan (emulog.txt is empty after a force-stop, and my log grep matched nothing): prove it from the core's own start-up line before saying "Vulkan is no better".
- The stutter is FFX's, not the app's in general: Jak from the grid held worst 17 ms in most samples at the same settings. His screen runs at 120 Hz while the game presents 59.94: a doubled frame every ~2 s fits a pacing beat between the two, NOT YET MEASURED. Next: read how the core paces frames on Android (vsync / frame limiter / SurfaceView frame rate hint) and test asking the display for 60 Hz for the game surface.
- His own settings on the phone now (he set them, leave them): Sharpness 3x, Graphics OpenGL, Show frame rate ON, Fast disc OFF. Tests pass settings for one run only.
- **ALL FOUR TABS WORK (build 18, 21:54 phone time).** His report: "no other tabs work and touch screen doesnt work when in the app ui itself". CAUSE: the three other tabs were never built (they said SOON); touch on the covers did work (a test tap opened a game) but one tap used to only move the frame. BUILT from the mock-up, each checked by a real tap on the phone:
  - SETTINGS (D:\oasis-ps2\app\src\main\java\com\oasis\ps2\Settings.kt): Sharpness (upscale_multiplier), Picture shape (AspectRatio: "Auto 4:3/3:2"=never stretched / 16:9 / Stretch), Graphics (Renderer: -1 auto / 12 OpenGL / 14 Vulkan), Fast disc (Speedhacks fastCDVD), Show frame rate (OsdShowFPS), Sound (SPU2/Output OutputMuted). Each row's value is READ from OASiS-PS2.ini, tap steps it, Core.set applies it live. Names/values from the core's Pcsx2Config.cpp and Config.h. PROVEN: tapping Show frame rate wrote OsdShowFPS=true then false in the ini.
  - SAVES (Saves object): both memory cards with size + last-written; BACK UP NOW (copies both cards to backups/<date>, never deletes); BRING IN YOUR OTHER CARDS (backs ours up, then copies his AetherSX2/ARMSX2 cards in by slot, his originals only read). PROVEN: tap made backups/2026-12-21_21-54-06 with both cards.
  - SEARCH: Android text box in our colours + its keyboard; filters the grid live. PROVEN: typing "jak" showed 1 of 3.
  - Bottom bar taps switch tabs (also L1/R1); one tap on a cover opens the game.
- Phone bootloader: SM-S942U, csc TMB (T-Mobile USA), ro.boot.flash.locked=1, verifiedbootstate=green. US carrier Samsung: bootloader locked, no OEM unlock. ROOT DECLINED (device-wide security change, can brick, not needed by the app).
- STILL OPEN from his earlier asks: load speed (fastCDVD now a toggle, measure its effect), OpenGL vs Vulkan worst-frame A/B, widescreen without HUD stretch, each game's own fps cap; covers are still letter tiles (cover art later).
- **LIBRARY WORKS ON HIS PHONE WITH HIS REAL FILES (build 16, 21:42 phone time; builds 14-15 CRASHED on starting any game: I called hideBars() before setContentView, NullPointerException in getInsetsController; fixed in 16 and re-checked: Jak from the grid, full screen, no phone bars, picture phone-game-fullscreen.png).** He flipped the all-files switch and picked a folder, but the wrong one (the Crash folder: it holds only a .cue, so 0 games) and could not change it; and our screen was drawn under the phone's button bar. FIXED and checked by picture: (1) the library view sits in a FrameLayout with fitsSystemWindows, so it stays inside the phone's bars upright and turned; (2) a FOLDER button top right, always there, plus CHOOSE ANOTHER FOLDER when a folder has no games; the browser opens one level above the folder in use; (3) browser redone: "YOU ARE IN", a BACK row, each folder says how many games it holds, one big USE THIS FOLDER · N GAMES FOUND button at the bottom (controller: A open, B back, X use); (4) covers per row = max(3, width dp / 120); (5) GameActivity hides the phone's bars. Folder now set to /Athersx2 stuff/Ps2 games: grid shows Final Fantasy X, Jak and Daxter, Tak. **Jak booted from the grid from his real file: 60.0 fps, 100 %, worst frame 17-28 ms.** Pictures: ps2-android\mockups\phone-library-grid.png, phone-browser-1.png, phone-jak-from-grid.png, phone-library-9.png (turned).
- Lesson: `adb install -r` closes the app; a key sent right after lands on his HOME SCREEN. Start the app and check topResumedActivity before sending any key.
- Small things left on the library: turned sideways the CONTINUE panel scrolls half out of view; the camera-cutout strip on the left is plain colour; BIOS "choose file" still uses Android's empty picker.
- **FOLDER ACCESS (21:33 phone time).** His report: "it cant access folder in root yet to pick my path". MEASURED: Android's own picker lists NOTHING on his phone ("No items" at the storage root and in every folder, "Can't use this folder"), also when opened plainly from the shell (`am start -a android.intent.action.OPEN_DOCUMENT_TREE`) and in the single-file picker. Not our app. Cause inside Android not found (logcat shows ExternalStorageProvider.isRestrictedPath warnings "NoSuchFileException: /storage/emulated"; not proven to be it). He said look at how AetherSX2 does it: it holds NO storage permission (it uses that same picker, which worked for him in September); the baseline ARMSX2 uses all-files access (he granted it). DONE: our app now asks for all-files access (step 2 of set-up opens Android's settings; HE flips the switch) and has ITS OWN folder browser in our style (LibraryView.browser: USE THIS FOLDER row, folders below, A open, B up). Games are then plain paths. Picture: ps2-android\mockups\phone-library-2.png. NOT TESTED past step 2: waits for his switch.
- CONSEQUENCE TO FIX: "CHOOSE FILE" for the BIOS still uses Android's file picker, which is empty for him too. His BIOS is already in the app's folder, so it does not block him; make the BIOS step use our browser too.
- HIS WORD on our own FFX build (2026-12-22): "i am not worried aboutr size of are custom isos lol and we can take out ray tacing lol just leave the other ehcangments we made and are hero stuff" -> the phone FFX: no ray tracing; keep our other enhancements and the hero features; size no concern.
- **LIBRARY + FIRST-START SCREENS BUILT from the mock-up and installed (21:28 phone time).** Files: D:\oasis-ps2\app\src\main\java\com\oasis\ps2\LibraryActivity.kt (one drawn view: header, CONTINUE, 3-wide cover grid, bottom bar; controller D-pad/A/Y and touch), Library.kt (BIOS check and import, folder scan through Android's picker, last game), GameActivity.kt (the game screen, was MainActivity), Core.ensure(). Picture of the set-up screen on his phone: ps2-android\mockups\phone-library-1.png (step 1 shows his BIOS found; step 2 waits for HIM to pick the folder "Athersx2 stuff > Ps2 games"). NOT TESTED: the folder scan, the grid with real games, booting a picked (content://) game, controller navigation. Covers are letter tiles; SEARCH / SAVES / SETTINGS say SOON.
- Test start is now `am start -n com.oasis.ps2/.GameActivity --ez test true [--ez mute true] --es game <file> [--es set "sec|key|val;..."]`; the same `--es set` sent again changes a running game. Sound: he heard it ("audio working now"); the earlier silence was my test mute.
- Auto renderer chose OpenGL on his phone (emulog: "no rule steers this device to Vulkan"); Vulkan (Renderer=14) not compared yet. First minute on OpenGL: mean 16.7 ms, worst 33-39 ms = a doubled frame now and then; his "it seems kinda ..." may be that. To measure: OpenGL vs Vulkan worst frame, back to back.
- HIS ASKS STILL OPEN (2026-12-22, his words): "uncap the fps for the actully games them self" (a game's own frame cap: FFX's logic is 30; the patch collection has NO 60 fps patch for SLUS-20312, only widescreen; ours must come from studying the game, as on PC); "take all pcsx2 features and put in are app even the fit to screen feature but dont let it scretehc images or ui" (true wide picture: patches.zip has FFX's Widescreen 16:9 by nemesis2000, now packed in the app, not switched on; his screen is 19.5:9; the HUD must not stretch: study); "we cna make are ps2 iso ffx" (patch the game itself with what we know of FFX's PS2 code, projects\ffx-ps2); faster loads (fastCDVD off in his baseline run; our app default not checked); audio buffer.
- APK grew 50 -> 81 MB at build 10: cause not looked at yet (patches.zip is 2 MB, so something else).
- **MILESTONE 1 PASSED (2026-12-21 21:25 phone time): FFX RUNS IN OUR OWN APP on his phone.** Picture: ps2-android\mockups\oasis-boot-3.png (the opening campfire scene). STATS lines: 59.9-60.0 fps, speed 100 %, mean frame 16.7 ms, worst 33-39 ms, in the first minute. Sound muted by the test flag (not heard). Pad not tried (he was not playing). App: 50 MB, permissions vibrate + wake lock.
  - Build problems met and fixed, in order: Gradle refuses a Provider as assets dir (plain path); five Host functions are declared in ImGui/FullscreenUI.h; SDL already owns JNI_OnLoad (ours removed, Java found at init); the core needs Native::onPadRumble and Host::Internal::GetTranslatedStringImpl (written); SDL's native side wants its Java classes at load (SDL's own java folder added as a source dir).
  - TEST START (no touching the phone, works on a locked phone without unlocking it, muted): `adb shell am start -n com.oasis.ps2/.MainActivity --ez test true --es game <file>`; one-run settings: `--es set "section|key|value;..."`. Debug builds only.
  - FILES FOR THE APP MUST BE OWNED BY THE APP: a file the adb shell copies into Android/data/com.oasis.ps2 is hidden from the app ("Requested filename ... does not exist", his black screen 21:20). Copy with `cat src | run-as com.oasis.ps2 sh -c 'cat > dst'`. Paths as /storage/emulated/0/..., not /sdcard/....
  - ON THE PHONE NOW (mine to delete when testing ends): Android/data/com.oasis.ps2/files/test-games/ffx-TEST-COPY.iso (4.5 GB copy of his FFX image) and bios\SCPH-39001... (copy of HIS dump from "Athersx2 stuff/Ps2 games/bios"). His originals untouched.
  - FOUND: "/sdcard/Athersx2 stuff/Ps2 games" is also the data folder he gave the BASELINE app (its PCSX2-Android.ini, emulog, memcards, cache are there): he played FFX in the baseline with fastCDVD = false, Vulkan through a Turnip driver their app downloaded, 1x resolution, sound 50/20 ms time stretch. His slow loads were measured-by-feel THERE.
  - HIS WORD: "make sure you use are mock up degins to bukdl the ui" -> the app's screens are built from ps2-android\mockups\ui-mock-v1.html, nothing else.
- OUR OWN APP STARTED (his word: "make it fully are own port so we ahve acess to all the code and change what we need"; motto: "we make the inmposible posible"). Project: **D:\oasis-ps2** (on D: because this folder's path has spaces, which native Android builds trip on). id com.oasis.ps2, name OASiS PS2, our icon, Kotlin with NO libraries, permissions: vibrate + wake lock only.
  - `app\src\main\cpp\oasis_bridge.cpp`: OUR bridge onto the core (all 56 Host:: functions the core asks for, the CPU thread, surface, pad, stats, picked-file opening). Replaces their native-lib.cpp + remote_play.
  - `app\src\main\java\com\oasis\ps2\Core.kt` (the JNI door), `MainActivity.kt` (milestone 1: game full screen, Xbox pad mapped by position, Android's file picker for the game, STATS line to logcat tag OASiS every 2 s). Test start without the picker: `am start -n com.oasis.ps2/.MainActivity --es game <path or content uri>`.
  - The core is built from D:\ps2-android-sources\ARMSX2 through its own CMakeLists with OUR switch `-DOASIS_BRIDGE=<file>` (second change of ours in their tree; first was the .cmd linker fix). Data folder on the phone: /sdcard/Android/data/com.oasis.ps2/files (bios\, resources\, OASiS-PS2.ini).
  - Build: `bash D:\oasis-tools\android\build-oasis.sh <n>` -> log D:\oasis-tools\android\logs\oasis-<n>.log. FIRST BUILD RUNNING when this was written: not yet known to compile.
  - NOT DONE: library/settings/quick menu of the mock-ups, saves with backups, covers, heat governor, rumble, second pad, memory access for heroes (the bridge is the place: in-process, no PINE needed), PINE.
- HIS WORD after seeing it (2026-12-22): "is this are own app really it seem like it was all ready made i want to fuly make are own". TRUE: what is installed is THEIR app (339 Kotlin/Java files + an 8,062-line native-lib.cpp bridge) with our icon and name. DECIDED: our own app = our own Kotlin app + our own small JNI bridge onto the core library (libemucore); none of their screens, permissions, Discord, remote play, news, achievements. The core (the PS2 itself: recompilers, GS, SPU2) stays the open one. The installed build is only the measuring baseline.
- HE ASKED: faster loads ("a bit to scene change ... even in ffx"), the audio buffer, games: Jak, FFX, Tak and the Power of Juju. READ IN THE CORE: (1) `EmuCore/Speedhacks fastCDVD` halves every disc read/sector delay shorter than a full seek (CDVD.cpp CDVDREAD_INT / CDVDSECTORREADY_INT; full seeks kept because of Tales of the Abyss, their comment); GameIndex.yaml turns it on for no game. (2) Sound: Oboe back end, time stretch, buffer 50 ms, output latency 20 ms (AudioStreamTypes.h DEFAULT_BUFFER_MS / DEFAULT_OUTPUT_LATENCY_MS). NOT MEASURED: nothing has run in our install (its bios folder is empty). To study, not promised: lifting the frame limit while the disc is being read with no picture change (FFX streams voice and music from disc during play, so "disc busy" alone cannot be the trigger).
- WHERE HIS THINGS ARE ON THE PHONE (read only): AetherSX2 (xyz.aethersx2.android) holds his BIOS (files\bios, one 4 MB dump) and his memory cards (files\memcards\Mcd001.ps2 last written 2026-10-15, Mcd002.ps2). SAVES: never touch those; our app gets COPIES. The other ARMSX2 build has an empty bios folder (never set up).
- INSTALLED ON HIS PHONE on his word ("installs it but give a ps2 icon that fit are app"), 2026-12-21 20:58 phone time: id com.armsx2, shown as "OASiS PS2" with OUR ICON (disc + play mark in the amber clipped frame; res\drawable\ic_launcher_background/foreground/monochrome.xml, preview ps2-android\mockups\icon-v1.html). Started once over adb: stays up, no crash in logcat's crash buffer, shows THEIR first-start wizard (picture ps2-android\mockups\phone-first-start.png). Inside it still says ARMSX2: only the icon and name are ours so far. I did not tap through the wizard: folders, BIOS and games are his to pick.
- The label comes from the build line: `"-Parmsx2.appLabel=OASiS PS2"` in D:\oasis-tools\android\build-armsx2.sh. The id stays com.armsx2 for the baseline (changing it later means a fresh app with fresh data: move saves first).
- ALREADY ON HIS PHONE (pm list, not touched): come.nanodata.armsx2.debug, xyz.aethersx2.android, net.rpcsx. Ours does not share an id with any of them. Never uninstall or touch those: his saves may be in them.
- NEXT: he finishes the wizard with his own BIOS and one game; then measure over adb (frame times, thermal status, skin temperature every few seconds for 30 min) -> tools\phone-test.ps1 to write.
- FIRST APK BUILT ON THIS PC (ARMSX2 2.6.1 unchanged but for one build fix): D:\ps2-android-sources\ARMSX2\platforms\android\app\build\outputs\apk\github\debug\app-github-debug.apk, 98 MB, id com.armsx2, arm64-v8a, libemucore.so 39 MB. NOT installed on his phone (asked him 2026-12-22; wait for his yes). Not run anywhere yet.
- Build: `bash D:\oasis-tools\android\build-armsx2.sh` (sets JAVA_HOME, ANDROID_HOME, Rust, GRADLE_USER_HOME on D:, below-normal priority, 4 workers; logs in D:\oasis-tools\android\logs). Full build 8 min, rebuild 3 min.
- OUR ONE SOURCE CHANGE so far: 3rdparty\librashader\CMakeLists.txt uses the NDK's `...-clang.cmd` on a Windows host (cargo could not start the extension-less shell wrapper: os error 193, build-1.log).
- THEIR APP'S PERMISSIONS (apkanalyzer): microphone, camera, all-files access (MANAGE_EXTERNAL_STORAGE), install-packages, internet, local network, Bluetooth connect, vibrate, wake lock. It also ships WebRTC (libjingle_peerconnection, remote play). OUR APP MUST DROP what it does not need (his reason for the project is trust): keep vibrate, wake lock, Bluetooth for the pad, internet only for covers and only if he turns covers on; folders through Android's picker instead of all-files access. Study what each is used for before removing.
- From the pasted note, adopted: PINE on the phone is "found in source", NOT proven to run; every cross-device hit gets its own id so a reconnect cannot apply it twice.

## Tools, state 2026-12-22 (his "Install them")
- IN, checksums matched the publishers' own: Temurin JDK 17.0.21.1+2 (sha256 eafba094... from Adoptium's API) -> D:\oasis-tools\android\jdk17\jdk-17.0.21.1+2; Google command-line tools 17093898 (sha1 967ec3b3... from Google's repository2-3.xml) -> D:\oasis-tools\android\sdk\cmdline-tools\latest; Rust target aarch64-linux-android (RUSTUP_HOME/CARGO_HOME under D:\oasis-tools\rust). Downloads kept in D:\oasis-tools\android\dl.
- Defender scan could NOT be run from the AI's shell (MpCmdRun 0x80004005, Start-MpScan error): told him; the checksums are the check that was done.
- ALL IN since 2026-12-22 (he said "Accept them" to Google's SDK licences): platform-tools (adb 1.0.41), platforms;android-37.0, ndk;29.0.14206865, cmake;3.31.6 under D:\oasis-tools\android\sdk (2.8 GB). TRAP: sdkmanager.bat must be called through `cmd /c` with each "name;version" in double quotes (from PowerShell): Git Bash and plain cmd split at the `;` and it says "Package 3.31.6 not found".
- NEXT: `python app/src/main/cpp/3rdparty/shaderc/utils/git-sync-deps` in platforms\android (fetches 7 pinned libraries from Google/Khronos/Abseil GitHub), then `gradlew.bat :app:assembleGithubDebug` with JAVA_HOME = jdk17, ANDROID_HOME = the sdk (Gradle 9.4.1 comes down by itself). They build on Ubuntu; Windows unproven. Run in the background, below-normal priority.
- UI MOCK v1: ps2-android\mockups\ui-mock-v1.html (five screens at 360x780 dp: library, game page, first start, settings, in-game quick menu). Style from his Deadlocked glow-up mockups (ratchet\GLOWUP-UI.md palette lines 167-169, Bahnschrift). Shown to him 2026-12-22; HIS VERDICT NOT GIVEN YET. His words: "make some mock ui desgins that fit my artstyle ... account for everthin no mistakes".
- HIS WORDS (same hour): "i donrt like how retroarch handle it i want a really nice easy to under stand and it should also grab cover art for each game". So: our UI is simple and clear (not RetroArch's menus), a cover per game fetched automatically. Cover source: to be chosen by study (an open cover database keyed by the game's serial; only pictures are fetched, never games).

## DECIDED BY HIM 2026-12-22 (after seeing mock v1)
- "yes build it": the mock's look is accepted as the base.
- "i dont need ui touch contoller for my emualtor i only use contoller when i play": NO touch controls at all. Nothing drawn over the game. Every app screen must work with the controller alone (focus highlight, D-pad/stick moves, confirm/back, a button for the quick menu); touch still works for menus. Which controller he uses: NOT ASKED YET, read it from the phone when it is plugged in.

## TESTING PLAN (his words 2026-12-22: "build and test on pc around that to make sure it work on my phone wihtout having me testing a bunch of builds")
- ON THE PC, no phone needed: (1) the build itself; (2) the app shell (library, loaders, saves, settings, controller-only navigation) in Google's Android emulator with an x86_64 image set to his screen (1080x2340, 480 dpi, 120 Hz) - to be installed, not in yet; (3) the core's own unit tests (ARMSX2 has pcsx2-eerunner / vurunner / gsrunner and tests\): how to run ARM64 code on this x86 PC (an ARM64 emulator image or QEMU, slow) is to be studied, NOT known yet.
- NOT POSSIBLE ON THE PC, told him straight: real speed, heat/throttling, and the Adreno 840's own Vulkan driver. An x86 PC cannot stand in for those; numbers from it would be guesses.
- SO HE TESTS ONCE, NOT MANY TIMES: he plugs the phone in once with USB debugging on; from then the AI installs builds, starts games, reads frame times, temperatures and logs over adb by itself (scripts to write: tools\phone-test.ps1). He only plays when a build has already passed those.

## HIS IDEA 2026-12-22 (not started): heroes talk between the PC and the phone
- His words: "wodner if i can my heros talk lmao from pc to adnorid". FOUND IN THE SOURCE (ARMSX2 PINE.md): the core has a PINE listener on Android too, TCP 127.0.0.1 on the slot (default 28011, `EnablePINE = true`), with memory reads/writes and debugger frames. PINE is the same wire our PC side already speaks to PS2 games (Ring Gate; D:\ratchet-sources\ps2-native-recomp\host\ringgate\pine.cpp). `adb forward tcp:28011 tcp:28011` would carry it over the USB cable; over Wi-Fi it would need the listener opened beyond 127.0.0.1 (a change of ours, private network only).
- So the path: phone game <-PINE-> PC bridge <-> THE OASiS / s&box, sending a hero's state (who, where, health, action, hits) and applying hits by the proven rule (health only). NOT a moved process: the hero's library keeps running on the PC. After the app itself works.

## What he asked (his words, 2026-12-22)
- "i want are own pcsx2 andorid vierosn using there open soruce code ... removed the exe and gui and making are own for app and iso bios loader and save file system"; "make sure it doesnt lag when thermnal throtle kicks"; "make all it seetins and ui page it own"; "it only has to work for my phoen ia m not sharing this one"; "ill let you pick make it work for my phone only".
- "all the one i tried that are out are reallyt bad crashy or virus and the good one got taken down ... make my own i can trust ... it can suport other emuiltor beside ps2 we could make it mulit emultor".
- So: ONE app of ours, PS2 first, built so other open-source emulator cores can be added behind the same library, settings, saves and heat handling. Private, never shared, never uploaded. BIOS and games are his own dumps: never download one.

## His phone (his DevCheck screenshots, 2026-12-22)
- Galaxy, Snapdragon 8 Elite Gen 5 for Galaxy (SM8850, 3 nm, ARMv9-A, arm64-v8a only): 6 Oryon Performance 384-3628 MHz + 2 Oryon Prime 768-4742 MHz, governor walt.
- Adreno 840 (840v2, 1300 MHz, 12 CUs), Vulkan 1.4.295, OpenGL ES 3.2 V@0842.19.13.
- 12 GB LPDDR5X (11.62 usable; 6.88 used at capture), ZRAM 17.18 GB lzo-rle. 256 GB UFS, 84 GB free.
- Screen 1080 x 2340, 6.29", 20-120 Hz, HDR10/HDR10+/HLG, wide colour.

- READ FROM THE PHONE OVER adb 2026-12-22 (he plugged it in and allowed this PC; read only, nothing installed): model SM-S942U, device m1q, Android 17 (API 37 = the app's own target), arm64-v8a only, memory page 4096, screen 1080x2340 at 480 dpi, /data 79 GB free of 221. Idle: thermal status 0, skin sensors 37.4 and 29.1 C, battery 26.8 C. HIS CONTROLLER (read 2026-12-22 after he connected it): "Xbox Wireless Controller", Bluetooth (bus 0x0005), vendor 0x045e product 0x0b13, has a vibrator; sticks with dead zone 0.125 (Z/RZ = right stick), analog triggers 0..1 with dead zone 0.062, D-pad as HAT_X/HAT_Y. So: button pictures in the app are Xbox's (A B X Y, LB RB, LT RT, View, Menu), mapped to the PS2 pad by position (A=Cross, B=Circle, X=Square, Y=Triangle); rumble can be passed through; the PS2's pressure-sensitive face buttons have no equal on it (games that need pressure: an option to study).
- adb: D:\oasis-tools\android\sdk\platform-tools\adb.exe (from Git Bash set MSYS_NO_PATHCONV=1). Useful reads: `dumpsys thermalservice` (status and skin temperatures), `dumpsys battery`, `dumpsys input`, `wm size`.

## The path chosen, and why
- READ (ARMSX2 README, checked against its tree): upstream PCSX2's recompilers are x86-64 only; ARM gets the interpreter. ARMSX2 (GPL-3, fork of PCSX2) has native ARM64 recompilers: pcsx2\arm64\ holds iR5900*-arm64.cpp (EE), iR3000A-arm64.cpp (IOP), iCOP2/VU, iFPU, Vif_Dynarec/NEON. README claims EE, VU, IOP jits complete, a hardware-accurate software renderer and Adreno/Mali driver back ends. CLAIMS NOT MEASURED BY US.
- So: start from ARMSX2's core (not upstream PCSX2: that would mean writing the recompilers ourselves), keep the core, replace the app around it with ours. GPL-3 allows private changes; he does not share it.
- Source: D:\ps2-android-sources\ARMSX2 (shallow clone, commit 718edfba, 2026-12-21, 539 MB). Android app: platforms\android (Gradle + NDK, thin CMake on the root core; applicationId com.armsx2; arm64-v8a only; minSdk 26, compile/target 37).

## Build recipe (READ .github\workflows\build-all.yml, the Android job; they build on Ubuntu, Windows NOT proven)
- Java 17; Android SDK; `sdkmanager "ndk;29.0.14206865" "cmake;3.31.6"` (3.22.1 fails on shaderc's deps); `python3 app/src/main/cpp/3rdparty/shaderc/utils/git-sync-deps` (downloads shaderc's deps); `rustup target add aarch64-linux-android`; `./gradlew :app:assembleRelease`.
- On this PC now: JDK 25 only (need 17), ninja, Rust in D:\oasis-tools\rust; NO Android SDK, NDK, adb.
- To install (official sources, scan, tell him): Temurin JDK 17 (zip, beside the others), Android command-line tools + platform-tools (adb) + NDK 29.0.14206865 + cmake 3.31.6 into D:\oasis-tools\android, Rust's Android target. Several GB.

## Order
1. Tools in, build ARMSX2 unchanged (APK). 2. He turns on USB debugging (HIS setting) and plugs in; install; measure his games: frame times, temperatures over 30 minutes. 3. Our own app shell (library, settings, loaders through Android's file picker, saves with backups). 4. Heat governor: read Android's thermal headroom, lower resolution before the phone throttles, never game speed. 5. Per-game tuning. 6. Other cores behind the same shell (each chosen and studied on its own; open source only).

## Rules
- Never guess: every setting from a measurement on HIS phone. Never download BIOS/games. Nothing shared. Saves never lost: backups before any change of core version.
- HIS GAMES ON THE PHONE (read only, 2026-12-22): /sdcard/Athersx2 stuff/Ps2 games/ holds Jak and Daxter - The Precursor Legacy (USA), Tak and the Power of Juju (USA).iso, Final Fantasy X (USA, Canada).iso. Asked him whether I may copy his BIOS dump from AetherSX2's folder into our app's bios folder and point our app at that games folder for the measurement; wait for his yes.
