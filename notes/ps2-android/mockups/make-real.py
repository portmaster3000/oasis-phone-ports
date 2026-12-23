# make-real.py <game>   Makes a game's REAL launcher page (the phone app's assets/launcher.html) from its approved mock-up
# (<game>-prelauncher-mock-v1.html): the mock-up's own head, styles and layout, with the script replaced by <game>-real.js, whose rows
# do real things (Settings.kt keys, A.play) or say "Not built yet". Every made-up save value and TEST note of the mock-up is taken out
# here (HEAD below, per game). Run from projects\. Writes D:\oasis-<game>-android\app\src\main\assets\launcher.html and a PC copy
# mockups\<game>-launcher-real.html (stills: real-stills.sh <game> <p> <sel> ...).
import re, sys
g = sys.argv[1]
s = open('ps2-android/mockups/%s-prelauncher-mock-v1.html' % g, encoding='utf-8').read()
head, rest = s.split('<script>', 1)
head = re.sub(r'<!--.*?-->', '<!-- THE REAL PRE-LAUNCHER PAGE of the phone app, made by ps2-android/mockups/make-real.py from the approved mock-up\n'
              '     (its header says what is the game\'s own and what is ours). NOTHING OF THE GAME IS IN THE APP: pictures, boot film, sounds and\n'
              '     music are files in the app\'s folder on the phone (files/launcher/), made from HIS disc by our PC port. -->', head, count=1, flags=re.S)
head = head.replace('launcher mock-up v1', 'launcher')
# per game: (pattern, replacement) pairs that take the mock-up's made-up values out of the page's elements
HEAD = {
 'sotc': [(r'<div class="gbox">MEMORY CARD.*?</div>\s*<div class="note"[^>]*>.*?</div>', '<div class="gbox" id="cardbox"></div>'),
          (r'<img id="logo" src="sotc-frames/logo.png">', '<img id="logo">')],
 'okami': [(r'<b>Kamiki Village</b>.*?</div></div>', '<b>Memory Card</b><u id="sv1"></u><u id="sv2"></u><u id="sv3"></u></div>')],
 'gta3': [(r'<div id="hud">.*?</div></div>', '<div id="hud"><div class="c" id="clk"></div></div>'),
          (r'<div id="place">Portland</div>', '<div id="place">Liberty City</div>')],
 'simpsons': [(r'<div id="signt">.*?</div>', '<div id="signt">CARD<small id="sg1" style="font-size:19px;line-height:23px;width:230px;margin:2px auto 0"></small><small id="sg2" style="font-size:19px;line-height:23px;width:170px;margin:0 auto"></small></div>')],
}
for pat, rep in HEAD.get(g, []):
    head, n = re.subn(pat, rep, head, count=1, flags=re.S)
    if n != 1: sys.exit('pattern not found: ' + pat)
head = re.sub(r'<div class="note"[^>]*>.*?</div>', '', head, flags=re.S)
js = open('ps2-android/mockups/%s-real.js' % g, encoding='utf-8').read()
out = head + '<script>' + js + '</script></body></html>\n'
for bad in ('TEST', 'class="note"'):
    if bad in out: sys.exit('still in the page: ' + bad)
for p in ('D:/oasis-%s-android/app/src/main/assets/launcher.html' % g, 'ps2-android/mockups/%s-launcher-real.html' % g):
    open(p, 'w', encoding='utf-8').write(out)
print(g, 'written', len(out))
