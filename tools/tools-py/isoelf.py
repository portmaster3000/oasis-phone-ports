# Reads words of a PS2 game's main program straight from his disc image (read only): python isoelf.py <iso> <program name, e.g. SCUS_974.65> <addr hex> <count>
# ISO9660 root directory -> the file's sectors -> ELF program headers -> the guest address. Prints hex words and the same as floats.
import struct,sys
iso=open(sys.argv[1],'rb'); name=sys.argv[2].upper()
iso.seek(16*2048); pvd=iso.read(2048); lba,size=struct.unpack_from('<I',pvd,158)[0],struct.unpack_from('<I',pvd,166)[0]
iso.seek(lba*2048); d=iso.read(size); i=0; f=None
while i<len(d):
    n=d[i]
    if n==0: i=(i//2048+1)*2048; continue
    nm=d[i+33:i+33+d[i+32]].decode('latin1')
    if nm.upper().startswith(name): f=(struct.unpack_from('<I',d,i+2)[0],struct.unpack_from('<I',d,i+10)[0])
    i+=n
assert f,'not found'
iso.seek(f[0]*2048); e=iso.read(f[1]); phoff,phsz,phn=struct.unpack_from('<I',e,28)[0],struct.unpack_from('<H',e,42)[0],struct.unpack_from('<H',e,44)[0]
def at(a):
    for k in range(phn):
        t,off,va,pa,fs,ms=struct.unpack_from('<6I',e,phoff+k*phsz)
        if t==1 and va<=a<va+fs: return off+a-va
    return None
a=int(sys.argv[3],16)
for k in range(int(sys.argv[4])):
    o=at(a+4*k)
    if o is None: print('%X not in the file'%(a+4*k)); continue
    w=struct.unpack_from('<I',e,o)[0]; print('%X %08X %.4f'%(a+4*k,w,struct.unpack_from('<f',e,o)[0]))
