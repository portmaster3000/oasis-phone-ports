# png-frames.py <LauncherActivity.kt>...   Teaches a new app's launcher bridge to serve a cut-out picture: frame(n) looks for
# files/launcher/frame_<n>.jpg and, if there is none, frame_<n>.png (a logo with see-through ground, as Colossus's). Run once per app.
import sys
for k in sys.argv[1:]:
    t = open(k, encoding='utf-8').read()
    a = 'return if (f.isFile) "data:image/jpeg;base64,"'
    if 'frame_" + n.filter { it.isLetterOrDigit() } + ".png"' in t: print(k, 'already'); continue
    if a not in t: sys.exit(k + ': frame() not found')
    b = ('val p = File(Settings.dir(this@LauncherActivity), "launcher/frame_" + n.filter { it.isLetterOrDigit() } + ".png")\n'
         '            if (!f.isFile && p.isFile) return "data:image/png;base64," + android.util.Base64.encodeToString(p.readBytes(), android.util.Base64.NO_WRAP)\n'
         '            ' + a)
    open(k, 'w', encoding='utf-8', newline='\n').write(t.replace(a, b, 1)); print(k, 'done')
