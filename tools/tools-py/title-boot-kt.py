# title-boot-kt.py <game> <title frame> "<f:hexmask,f:hexmask,...>" "<where the numbers were measured>"
# Puts the HIDDEN BOOT + TITLE STATE into one phone app (as built by hand in the Simpsons app, 2026-12-25; ps2-android\HANDOFF.md):
#   native\android_window.cpp  through hidden-boot-patch.py (run that first; this script checks it)
#   Port.kt                    bootOver()
#   GameActivity.kt            the black cover, the title state with its card stamp, OASIS_BOOT_HIDE with the measured numbers
# Run once per app; a second run only replaces the numbers. The numbers are never guessed: the last argument says which PC run gave them.
import sys, re
g, frame, presses, source = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
k = 'D:/oasis-%s-android/app/src/main/java/com/oasis/%s/' % (g, g)
n = open('D:/oasis-%s-android/native/android_window.cpp' % g, encoding='utf-8').read()
if 'Port_bootOver' not in n: sys.exit('run hidden-boot-patch.py on this app first')
t = open(k + 'GameActivity.kt', encoding='utf-8', newline='').read()
nl = '\r\n' if '\r\n' in t else '\n'
tag = re.search(r'Log\.i\("(OASiS\w+)"', t).group(1)
env = '"$titleFrame' + (',' + presses if presses else '') + '"'
if 'val titleFrame' in t:
    t = re.sub(r'val titleFrame = \d+', 'val titleFrame = %d' % frame, t)
    t = re.sub(r'Port\.env\("OASIS_BOOT_HIDE", "[^"]*"\)', 'Port.env("OASIS_BOOT_HIDE", %s)' % env, t)
    t = re.sub(r'        // MEASURED: [^\r\n]*', '        // MEASURED: ' + source, t)
    open(k + 'GameActivity.kt', 'w', encoding='utf-8', newline='').write(t); print(g, 'numbers replaced'); sys.exit()
p = open(k + 'Port.kt', encoding='utf-8', newline='').read(); a = '    @JvmStatic external fun skip(on: Boolean)'
if 'bootOver' not in p:
    if a not in p: sys.exit('Port.kt: no skip()')
    open(k + 'Port.kt', 'w', encoding='utf-8', newline='').write(p.replace(a, a + ('\r\n' if '\r\n' in p else '\n') + '    @JvmStatic external fun bootOver(): Boolean'))
def once(s):
    if t.count(s) != 1: sys.exit('GameActivity.kt: not found once: ' + s[:60])
a = '        setContentView(view)'; once(a)
t = t.replace(a, a + nl + '''        // HIDDEN BOOT's black cover (see the TITLE STATE block below): on until the native side says the game has reached its title.
        if (!intent.getBooleanExtra("continue", false) && !intent.getBooleanExtra("plainboot", false)) {
            val cover = android.view.View(this); cover.setBackgroundColor(android.graphics.Color.BLACK)
            addContentView(cover, android.view.ViewGroup.LayoutParams(-1, -1))
            val h = android.os.Handler(android.os.Looper.getMainLooper())
            h.postDelayed(object : Runnable { override fun run() { if (Port.bootOver()) { (cover.parent as? android.view.ViewGroup)?.removeView(cover); bootOver?.invoke() } else h.postDelayed(this, 50) } }, 50)
        }'''.replace('\n', nl))
a = '        Settings.blankCard(this)'; once(a)
t = t.replace(a, a + nl + ('''        // HIDDEN BOOT + TITLE STATE (his word 2026-12-25: the launcher plays the boot logos, "dont need to see the boot loader twice").
        // First start: the game really boots (every step, the card check too), fast-forwarded behind the black cover with no sound, the
        // pad presses below skipping its films, and is shown at its title frame; there the port writes a state file (main.cpp's own
        // --save-state frame:file). Next starts load that state (--load-state): the title is up at once. The state is used ONLY while the
        // memory card file is byte for byte what it was when the state was made and the app has not been updated: the state holds whatever
        // the game read from the card while booting, so with a changed card it would work from old card data (saves at risk). Any
        // difference = a real hidden boot again, which makes a new state. Not on Continue. TEST: --ez plainboot true = the plain boot.
        // MEASURED: ''' + source + '''
        val titleFrame = ''' + str(frame) + '''
        val fresh = !intent.getBooleanExtra("continue", false) && !intent.getBooleanExtra("plainboot", false)
        val titleState = java.io.File(Settings.dir(this), "launcher/title.state"); val titleStamp = java.io.File(Settings.dir(this), "launcher/title.stamp")
        val stamp = if (!fresh) "" else try {
            val md = java.security.MessageDigest.getInstance("MD5"); Settings.card(this).inputStream().use { s -> val b = ByteArray(1 shl 16); while (true) { val n = s.read(b); if (n < 0) break; md.update(b, 0, n) } }
            md.digest().joinToString("") { "%02x".format(it) } + ":" + packageManager.getPackageInfo(packageName, 0).lastUpdateTime + ":" + titleFrame
        } catch (e: Exception) { "" }
        val useState = fresh && stamp.isNotEmpty() && titleState.exists() && (try { titleStamp.readText() } catch (e: Exception) { "" }) == stamp
        if (fresh && !useState) {
            titleStamp.delete(); titleState.delete(); titleState.parentFile?.mkdirs()
            Port.env("OASIS_BOOT_HIDE", ''' + env + ''')
            if (stamp.isNotEmpty()) bootOver = {   // the state is written by the game thread a moment after the title frame: wait for the file, then stamp it
                val h = android.os.Handler(android.os.Looper.getMainLooper()); var tries = 0
                h.postDelayed(object : Runnable { override fun run() { if (titleState.exists()) titleStamp.writeText(stamp) else if (++tries < 100) h.postDelayed(this, 200) } }, 500)
            }
        }
        Log.i("''' + tag + '''", "start: " + (if (useState) "from the title state" else if (fresh) "hidden boot, making a title state" else "plain"))''').replace('\n', nl))
a = 'if (intent.getBooleanExtra("continue", false)) { it.add("--load-state"); it.add("newest") } }'; once(a)
t = t.replace(a, 'if (intent.getBooleanExtra("continue", false)) { it.add("--load-state"); it.add("newest") } else if (useState) { it.add("--load-state"); it.add(titleState.path) } else if (fresh && stamp.isNotEmpty()) { it.add("--save-state"); it.add("$titleFrame:" + titleState.path) } }')
a = '    private var skipping = false'; once(a)
t = t.replace(a, '    private var bootOver: (() -> Unit)? = null   // set in onCreate when this start makes a title state' + nl + a)
open(k + 'GameActivity.kt', 'w', encoding='utf-8', newline='').write(t); print(g, 'done')
