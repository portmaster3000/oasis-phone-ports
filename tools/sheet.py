# Contact sheet of a folder of PNGs (8-bit RGB/RGBA, not interlaced) with no outside library: own PNG reader and writer.
# usage: sheet.py <folder> <out.png> [thumb=64] [per_row=24] [min_w=0]   (prints the file name of every cell, row by row)
import sys,zlib,struct,os
def rd(p):
    b=open(p,'rb').read(); i=8; idat=b''; pal=None; trns=None
    while i<len(b):
        n,t=struct.unpack_from('>I4s',b,i); c=b[i+8:i+8+n]; i+=12+n
        if t==b'IHDR': w,h,bd,ct,_,_,il=struct.unpack('>IIBBBBB',c)
        elif t==b'IDAT': idat+=c
        elif t==b'PLTE': pal=c
        elif t==b'tRNS': trns=c
    if bd!=8 or il: return None
    ch={2:3,6:4,3:1,0:1,4:2}[ct]; raw=zlib.decompress(idat); st=w*ch; out=bytearray(h*st); prev=bytearray(st); o=0
    for y in range(h):
        f=raw[o]; line=bytearray(raw[o+1:o+1+st]); o+=1+st
        if f==1:
            for x in range(ch,st): line[x]=(line[x]+line[x-ch])&255
        elif f==2:
            for x in range(st): line[x]=(line[x]+prev[x])&255
        elif f==3:
            for x in range(st): line[x]=(line[x]+(((line[x-ch] if x>=ch else 0)+prev[x])>>1))&255
        elif f==4:
            for x in range(st):
                a=line[x-ch] if x>=ch else 0; bb=prev[x]; c2=prev[x-ch] if x>=ch else 0; p=a+bb-c2; pa=abs(p-a); pb=abs(p-bb); pc=abs(p-c2)
                line[x]=(line[x]+(a if pa<=pb and pa<=pc else bb if pb<=pc else c2))&255
        out[y*st:(y+1)*st]=line; prev=line
    def px(x,y):
        q=out[y*st+x*ch:y*st+x*ch+ch]
        if ct==6: return q[0],q[1],q[2],q[3]
        if ct==2: return q[0],q[1],q[2],255
        if ct==3: return pal[q[0]*3],pal[q[0]*3+1],pal[q[0]*3+2],(trns[q[0]] if trns and q[0]<len(trns) else 255)
        return q[0],q[0],q[0],255
    return w,h,px
def wr(p,w,h,rgb):
    raw=b''.join(b'\0'+bytes(rgb[y*w*3:(y+1)*w*3]) for y in range(h))
    def ck(t,c): return struct.pack('>I',len(c))+t+c+struct.pack('>I',zlib.crc32(t+c))
    open(p,'wb').write(b'\x89PNG\r\n\x1a\n'+ck(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))+ck(b'IDAT',zlib.compress(raw,6))+ck(b'IEND',b''))
if __name__=='__main__':
    d,outp=sys.argv[1],sys.argv[2]; T=int(sys.argv[3]) if len(sys.argv)>3 else 64; N=int(sys.argv[4]) if len(sys.argv)>4 else 24; mw=int(sys.argv[5]) if len(sys.argv)>5 else 0
    cells=[]
    for f in sorted(os.listdir(d)):
        if not f.endswith('.png'): continue
        r=rd(os.path.join(d,f))
        if r and r[0]>=mw: cells.append((f,r))
    rows=(len(cells)+N-1)//N; W=N*(T+2); H=rows*(T+2); img=bytearray([40,0,60])*(W*H)
    for i,(f,(w,h,px)) in enumerate(cells):
        cx=(i%N)*(T+2); cy=(i//N)*(T+2)
        for y in range(T):
            for x in range(T):
                r,g,b,a=px(x*w//T,y*h//T); a=min(a*2,255) if a<=128 else 255   # PS2 alpha: 128 = opaque
                k=((cy+y)*W+cx+x)*3; img[k]=(r*a+90*(255-a))//255; img[k+1]=(g*a+90*(255-a))//255; img[k+2]=(b*a+90*(255-a))//255
    wr(outp,W,H,img)
    for r in range(rows): print(r,' '.join(f[:6] for f,_ in cells[r*N:(r+1)*N]))
