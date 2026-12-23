# heatline.py <launcher.html>...   Adds the phone's heat line to a launcher page (his word 2026-12-23: "make sure each game account
# for thermal throttling"). The text is the app's own Heat.text (bridge info('heat')): whether the phone is holding its processor
# back, read from the phone, nothing changed on it. Dim while the phone runs at full speed, amber when it is held back, so he knows a
# slow game is the phone's heat and not the port. SHOWN ONLY WHILE THE PHONE HOLDS BACK (v2, 2026-12-25: the always-on line sat over the boot
# films and menus). An older block in the page is replaced; run again after a page is regenerated.
import sys
ADD = '''<div id="heat" style="position:fixed;left:0;right:0;top:6px;text-align:center;font:600 12px Arial,sans-serif;letter-spacing:1px;color:rgba(255,255,255,.38);text-shadow:0 1px 2px #000;pointer-events:none;z-index:50"></div>
<script>(function(){var B=window.Android;if(!B||!B.info)return;function h(){var t=String(B.info('heat')||''),e=document.getElementById('heat');var b=t.indexOf('HELD BACK')>=0;e.textContent=b?t:'';e.style.color='#ffb43c'}h();setInterval(h,15000)})();</script>
'''
for f in sys.argv[1:]:
    t = open(f, encoding='utf-8').read()
    import re
    t = re.sub(r'<div id="heat".*?</script>\n', '', t, flags=re.S)
    i = t.rfind('</body>')
    if i < 0: sys.exit(f + ': no </body>')
    open(f, 'w', encoding='utf-8', newline='\n').write(t[:i] + ADD + t[i:]); print(f, 'done')
