# inline-frames.py <page.html> <frames folder> : writes <page>-phone.html, the same page with its pictures inside the file
# (const IMG={} in the page is filled with data: addresses of the folder's .jpg files), so one file shows anywhere, his phone too.
import sys,base64,glob,os
p,d=sys.argv[1],sys.argv[2]; s=open(p,encoding='utf-8').read(); assert 'const IMG={}' in s
m=','.join("'%s':'data:image/jpeg;base64,%s'"%(os.path.basename(f)[6:-4],base64.b64encode(open(f,'rb').read()).decode()) for f in sorted(glob.glob(d+'/frame_*.jpg')))
o=p.replace('.html','-phone.html'); open(o,'w',encoding='utf-8').write(s.replace('const IMG={}','const IMG={'+m+'}')); print(o,os.path.getsize(o))
