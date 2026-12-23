# blankcard.py <app folder>   Gives a phone app a formatted EMPTY memory card for its first start, for games that never offer to
# format one (Simpsons Hit & Run 2026-12-23: "card is unformatted. Continue / Retry", so it could never save). The card is made by
# scripts\mcformat.py of the PC port (nothing of any game is in it) and sits in the APK as assets/blank-card.ps2; the app copies it to
# its card file only when that file is missing or 0 bytes, so an existing card with saves is never touched.
import sys, glob, shutil
app = sys.argv[1]
shutil.copyfile('D:/oasis-tools/android/cards/empty-formatted.ps2', app + '/app/src/main/assets/blank-card.ps2')
s = glob.glob(app + '/app/src/main/java/com/oasis/*/Settings.kt')[0]; g = s.replace('Settings.kt', 'GameActivity.kt')
t = open(s, encoding='utf-8').read()
if 'fun blankCard' not in t:
    a = '    /** A copy of the memory card before every start'
    assert a in t
    t = t.replace(a, '''    /** A formatted empty card for a first start (assets/blank-card.ps2, made by the PC port's mcformat.py): this game never offers
     *  to format one, so with no card file it could never save. Only when the card file is missing or empty. */
    fun blankCard(c: Context) {
        val f = card(c); if (f.exists() && f.length() > 0L) return
        try { val n = File(f.path + ".new"); c.assets.open("blank-card.ps2").use { i -> n.outputStream().use { o -> i.copyTo(o) } }; n.renameTo(f) } catch (e: Exception) { }
    }

''' + a, 1)
    open(s, 'w', encoding='utf-8', newline='\n').write(t)
t = open(g, encoding='utf-8').read()
if 'Settings.blankCard' not in t:
    a = '        val args = Settings.apply(this, arrayListOf("--disc"'
    assert a in t
    open(g, 'w', encoding='utf-8', newline='\n').write(t.replace(a, '        Settings.blankCard(this)\n' + a, 1))
print('done', app)
