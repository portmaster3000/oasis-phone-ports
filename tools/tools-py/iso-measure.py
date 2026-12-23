# iso-measure.py <iso>...   READ ONLY. Measures what a "data pack without the disc file" could leave out, per disc (his word 2026-12-25:
# the phone apps must not need the .iso). Prints: size; sectors that are all one byte (empty padding); 64 KB blocks that repeat an earlier
# block (same md5: padding files copied over and over); the ISO 9660 file list's total and its biggest files (so padding files show by name).
# Nothing is written; no number here is a guess: it is counted from the disc file itself.
import sys, hashlib, struct, os
S = 2048
def walk(f, lba, size, path, out, seen):
    if lba in seen or size <= 0 or size > 8 << 20: return
    seen.add(lba); f.seek(lba * S); d = f.read(size); i = 0
    while i < len(d):
        n = d[i]
        if n == 0:
            i = (i // S + 1) * S; continue
        e = d[i:i + n]
        if len(e) < 34: break
        loc, ln = struct.unpack_from('<I', e, 2)[0], struct.unpack_from('<I', e, 10)[0]
        flags, nl = e[25], e[32]; name = e[33:33 + nl]
        if name not in (b'\x00', b'\x01'):
            nm = name.decode('ascii', 'replace').split(';')[0]
            if flags & 2: walk(f, loc, ln, path + nm + '/', out, seen)
            else: out.append((ln, path + nm, loc))
        i += n
for p in sys.argv[1:]:
    size = os.path.getsize(p); files = []
    with open(p, 'rb') as f:
        f.seek(16 * S); pvd = f.read(S)
        if pvd[1:6] == b'CD001':
            walk(f, struct.unpack_from('<I', pvd, 158)[0], struct.unpack_from('<I', pvd, 166)[0], '', files, set())
        f.seek(0); flat = 0; dup = 0; seen = set(); blocks = 0
        while True:
            b = f.read(65536)
            if not b: break
            blocks += 1
            if b.count(b[0:1]) == len(b): flat += len(b); continue
            h = hashlib.md5(b).digest()
            if h in seen: dup += len(b)
            else: seen.add(h)
    tot = sum(x[0] for x in files); files.sort(reverse=True)
    mb = lambda n: '%7.0f MB' % (n / 1048576)
    print('==', os.path.basename(p), mb(size), '| files', len(files), mb(tot), '| one-byte blocks', mb(flat), '| repeated blocks', mb(dup), '| could go', mb(flat + dup), flush=True)
    for ln, nm, loc in files[:8]: print('    ', mb(ln), nm)
