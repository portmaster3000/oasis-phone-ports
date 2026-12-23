# cardlook.py <card.ps2>  Says what a PS2 memory card image (8 MB, 528-byte pages) holds: formatted or not, and the root folder's entries.
# Layout read from the superblock itself (page size at 40, pages per cluster at 42, alloc offset at 52, rootdir cluster at 60).
import sys, struct
d = open(sys.argv[1], 'rb').read()
print('bytes', len(d), 'formatted', d[:28] == b'Sony PS2 Memory Card Format ', 'version', d[28:40])
if d[:28] != b'Sony PS2 Memory Card Format ': sys.exit()
ps, ppc = struct.unpack_from('<HH', d, 40); alloc, = struct.unpack_from('<I', d, 52); root, = struct.unpack_from('<I', d, 60)
def cluster(n):
    return b''.join(d[(n * ppc + i) * 528:(n * ppc + i) * 528 + ps] for i in range(ppc))
c = cluster(alloc + root)
mode, length = struct.unpack_from('<HxxI', c, 0)
print('root entries', length)
for i in range(min(length, 2)):
    e = c[i * 512:(i + 1) * 512]; m, ln = struct.unpack_from('<HxxI', e, 0)
    print(' ', hex(m), ln, e[64:96].split(b'\0')[0])
