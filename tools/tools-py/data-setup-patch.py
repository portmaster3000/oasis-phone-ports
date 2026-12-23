# data-setup-patch.py <game>...   Adds the "Get game data" screen (DataSetup.kt.tmpl) to an app: the screen's file, its entry and the
# INTERNET permission in the manifest (his yes, 2026-12-25 "both": only for fetching game data from his own PC on the home network;
# plain http to that PC, so usesCleartextTraffic), and the launcher opening it when the app has no game data. Safe to run twice.
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
for g in sys.argv[1:]:
    src = f'D:/oasis-{g}-android/app/src/main'
    pk = f'{src}/java/com/oasis/{g}'
    open(f'{pk}/DataSetup.kt', 'w', encoding='utf-8', newline='\n').write(open(f'{here}/DataSetup.kt.tmpl', encoding='utf-8').read().replace('@GAME@', g))
    p = f'{src}/AndroidManifest.xml'; t = open(p, encoding='utf-8').read()
    if 'DataSetup' not in t:
        a = '<uses-permission android:name="android.permission.WAKE_LOCK" />'; assert t.count(a) == 1, g
        t = t.replace(a, a + '\n    <!-- INTERNET: only DataSetup uses it, to fetch the game data from his own PC on the home network (his yes, 2026-12-25). -->\n    <uses-permission android:name="android.permission.INTERNET" />')
        a = 'android:allowBackup="false"'; assert t.count(a) == 1, g
        t = t.replace(a, a + ' android:usesCleartextTraffic="true"')
        a = '    </application>'; assert t.count(a) == 1, g
        t = t.replace(a, '        <!-- Get game data (first start, or from the launcher): exported only so a test can open it over the cable. -->\n        <activity android:name=".DataSetup" android:exported="true" android:screenOrientation="sensorLandscape" android:launchMode="singleTask"\n            android:configChanges="orientation|screenSize|screenLayout|keyboard|keyboardHidden|navigation|uiMode|density|smallestScreenSize" />\n' + a)
        open(p, 'w', encoding='utf-8', newline='\n').write(t)
    p = f'{pk}/LauncherActivity.kt'; t = open(p, encoding='utf-8', newline='').read()
    if 'DataSetup' not in t:
        a = 'super.onCreate(savedInstanceState)'; assert t.count(a) == 1, g
        nl = '\r\n' if '\r\n' in t else '\n'
        t = t.replace(a, a + nl + '        // No game data in the app\'s folder yet (a fresh install on another phone): the "Get game data" screen first.' + nl + '        if (!Settings.disc(this).exists()) { startActivity(Intent(this, DataSetup::class.java)); finish(); return }')
        open(p, 'w', encoding='utf-8', newline='').write(t)
    print(g, 'done')
