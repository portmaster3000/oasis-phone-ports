# cardfat.py <card.ps2>...  For a formatted card: how many clusters its allocation table marks as in use, and the root folder's entry count.
# Superblock fields (the same offsets runtime\src\iop\sio2.cpp checks at 40/42/44/48; the rest from the PS2 memory card file system
# description by Ross Ridge): alloc_offset @52, alloc_end @56, rootdir_cluster @60, ifc_list @80 (u32 each). A table entry with its top
# bit set is a cluster in use. A formatted EMPTY card: 1 cluster in use (the root folder), root entries 2.
import sys, struct
for f in sys.argv[1:]:
    d = open(f, 'rb').read()
    if d[:28] != b'Sony PS2 Memory Card Format ': print(f.split('/')[-2], 'NOT formatted'); continue
    ppc, = struct.unpack_from('<H', d, 42); alloc, end, root = struct.unpack_from('<III', d, 52); ifc, = struct.unpack_from('<I', d, 80)
    cl = lambda n: b''.join(d[(n * ppc + i) * 528:(n * ppc + i) * 528 + 512] for i in range(ppc))
    used = []
    ind = struct.unpack('<256I', cl(ifc))
    for fi, fc in enumerate(ind):
        if fc == 0xFFFFFFFF or fi * 256 >= end: break
        for j, v in enumerate(struct.unpack('<256I', cl(fc))):
            n = fi * 256 + j
            if n < end and v & 0x80000000: used.append(n)
    rl, = struct.unpack_from('<I', cl(alloc + root), 4)
    print(f.split('/')[-2], 'clusters in use', len(used), used[:8], 'root entries', rl)
