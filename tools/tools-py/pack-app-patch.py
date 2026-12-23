# pack-app-patch.py <game>...   The app uses the DATA PACK instead of the disc file when one is there (his word 2026-12-25: the phone
# apps must not need the .iso). Settings.disc(): files/pack/disc_manifest.tsv present -> the folder files/pack (the engine's
# disc::open takes a folder: runtime\src\disc_folder.cpp); else the .iso as before, so nothing changes for an app without a pack.
# The launcher's disc line says "data pack" then. Once per app (looks for "disc_manifest.tsv").
import sys, re
for g in sys.argv[1:]:
    k = 'D:/oasis-%s-android/app/src/main/java/com/oasis/%s/' % (g, g)
    t = open(k + 'Settings.kt', encoding='utf-8', newline='').read()
    if 'disc_manifest.tsv' in t: print(g, 'already'); continue
    a = 'fun disc(c: Context): File = dir(c).listFiles'
    if t.count(a) != 1: sys.exit(g + ': disc() not found once')
    t = t.replace(a, '/** The data pack (files/pack: the disc\'s own files and a list of where each sat on the disc, made on the PC by pack-slim.py and\n'
                     '     *  proven byte for byte against his disc) when it is there; else the disc file. */\n'
                     '    fun disc(c: Context): File = File(dir(c), "pack").takeIf { File(it, "disc_manifest.tsv").isFile } ?: dir(c).listFiles')
    open(k + 'Settings.kt', 'w', encoding='utf-8', newline='').write(t)
    l = open(k + 'LauncherActivity.kt', encoding='utf-8', newline='').read()
    m = re.search(r'"disc" -> Settings\.disc\(this@LauncherActivity\)\.let \{ if \(it\.exists\(\)\) ', l)
    if not m: sys.exit(g + ': launcher disc line not found')
    l = l[:m.end()] + 'if (it.isDirectory) "data pack (no disc file needed)" else ' + l[m.end():]
    open(k + 'LauncherActivity.kt', 'w', encoding='utf-8', newline='').write(l)
    print(g, 'done')
