# Lists MIPS code from one prepared code image (prepare-dl\<base>_<name>.bin): python imgdis.py <image> <start hex> <end hex>. Uses mdis.py's decoder.
import struct,sys,os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'mdis.py')).read()
ns={}; exec(compile(src[:src.find('\n',src.rfind('\n    '))] if False else src.split('\nst=')[0].split('\nf=')[0].split('\ndata=')[0],'m','exec'),ns); d=ns['d']
p=sys.argv[1]; base=int(os.path.basename(p)[:8],16); b=open(p,'rb').read()
for a in range(int(sys.argv[2],16),int(sys.argv[3],16),4): print('%X %s'%(a,d(a,struct.unpack_from('<I',b,a-base)[0])))
