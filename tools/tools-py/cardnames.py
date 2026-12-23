# cardnames.py <card.ps2>...  Lists every name found in directory-entry form on a card image (any page whose 512 data bytes start
# with a mode word that has the "exists" bit 0x8000 and a printable name at +64). A formatted EMPTY card shows only "." and "..".
import sys
for f in sys.argv[1:]:
    d = open(f, 'rb').read(); names = []
    for p in range(len(d) // 528):
        e = d[p * 528:p * 528 + 512]; m = e[0] | e[1] << 8
        n = e[64:96].split(b'\0')[0]
        if m & 0x8000 and m != 0xFFFF and n and all(32 <= c < 127 for c in n): names.append((p, hex(m), n.decode()))
    print(f.split('/')[-2], len(names), names[:12])
