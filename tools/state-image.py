# Makes a prepare image (bin + entries + ptr) of a stretch of memory out of a PC state file of OUR port (PS2STATE version 10: guest memory
# address A is at file offset 0x5C4 + A, the same layout proven for FFX in Card.kt). For code the PC translates WHILE RUNNING and the
# phone (no compiler) therefore needs built ahead. Usage: state-image.py <state> <from hex> <to hex> <name> <out dir> <entry hex>...
# .ptr = every 4-aligned word anywhere in the 32 MiB of memory that points into the stretch (the runner's own filter, function_starts_in,
# then keeps only those that sit right after a return); .entries = the addresses the game was seen to call (the phone's stop address).
import sys,struct
st,a0,a1,name,out=sys.argv[1],int(sys.argv[2],16),int(sys.argv[3],16),sys.argv[4],sys.argv[5]
s=open(st,'rb').read(); assert s[:8]==b'PS2STATE' and struct.unpack_from('<I',s,8)[0]==10
M=0x5C4; ram=s[M:M+0x2000000]; img=ram[a0:a1]
words=struct.unpack('<%dI'%(len(ram)//4),ram)
ptr=sorted({v for v in words if a0<=v<a1 and not v&3})
stem='%s/%08X_%s'%(out,a0,name)
open(stem+'.bin','wb').write(img)
open(stem+'.ptr','w',newline='\n').write(''.join('%08X\n'%p for p in ptr))
# EVERY function start of the stretch is an entry too (2026-12-22): the game reaches menu page handlers through computed jumps that no
# pointer word in memory shows at the moment of the state (phone stops "missing code at 0x0054AC20 / 0x0054AB08", both the word after a
# return's delay slot). A start = the first non-zero word after "jr ra" (0x03E00008) and its delay slot.
iw=struct.unpack('<%dI'%(len(img)//4),img); starts=set()
for i,w in enumerate(iw):
    if w==0x03E00008:
        j=i+2
        while j<len(iw) and iw[j]==0: j+=1
        if j<len(iw): starts.add(a0+j*4)
ent=sorted(set(int(e,16) for e in sys.argv[6:])|starts)
open(stem+'.entries','w',newline='\n').write(''.join('%08X\n'%e for e in ent))
print('function starts found: %d'%len(starts))
print('%s: %d KiB, %d pointer words, %d entries'%(stem,len(img)//1024,len(ptr),len(sys.argv)-6))
