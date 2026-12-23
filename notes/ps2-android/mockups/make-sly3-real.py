# Makes Sly 3's real launcher page (the app's assets/launcher.html) from the approved mock-up: the mock-up's head and layout, a script
# whose rows do real things. Run from projects\. Writes D:\oasis-sly3-android\app\src\main\assets\launcher.html and a PC copy here.
import re
s=open('ps2-android/mockups/sly3-prelauncher-mock-v1.html',encoding='utf-8').read()
head,rest=s.split('<script>',1)
head=re.sub(r'<!--.*?-->','''<!-- SLY 3'S PRE-LAUNCHER, the app's own page (2026-12-22), built from ps2-android/mockups/sly3-prelauncher-mock-v1.html after his
     "yes these are prefect keep fallowing rhis stil for each". The mock-up's header says what is the game's own and what is ours.
     NOTHING OF THE GAME IS IN THE APP: pictures (files/launcher/frame_<name>.jpg), boot film, sounds and music are files in the app's
     folder on the phone, made from HIS disc by our PC port. Every row does something real or says it is not built yet. -->''',head,count=1,flags=re.S)
head=head.replace('launcher mock-up v1','launcher')
head=re.sub(r'<div id="save">.*?</div></div>','<div id="save"></div>',head,count=1,flags=re.S)   # the mock-up's made-up save line
head=re.sub(r'<div class="note"[^>]*>.*?</div>','',head,flags=re.S)
js=open('ps2-android/mockups/sly3-real.js',encoding='utf-8').read()
for p in ('D:/oasis-sly3-android/app/src/main/assets/launcher.html','ps2-android/mockups/sly3-launcher-real.html'):
    open(p,'w',encoding='utf-8').write(head+'<script>'+js+'</script></body></html>\n')
print('written')
