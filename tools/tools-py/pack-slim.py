# pack-slim.py <iso> <pack folder>   THE DATA PACK THAT REPLACES THE DISC FILE ON THE PHONE (his word 2026-12-25: the apps must not need
# the .iso; only Jak/OpenGOAL keeps one). The pack folder is the engine's own "virtual disc folder" (tools\ps2_disc_toolkit extract;
# read by runtime\src\disc_folder.cpp: disc_manifest.tsv + disc_meta.bin + the disc's files; anything the manifest does not map reads as
# zero bytes). This tool:
#   1. takes out files that are one byte value from end to end (padding the disc was filled up with: Hit & Run's 1GB.000 is all 0x78):
#      the manifest line becomes FILL <sector> <bytes> <value> and the local file is removed; the engine gives that value there;
#   2. PROVES the pack: every byte of the disc file is compared with what the engine would read from the pack (spans from the pack's
#      files, zeros elsewhere). Prints PACK OK only when all of it matches; any difference is printed and the exit code is 1.
# The disc file is only read. Nothing here is a guess: a file is left out only when every byte of it was read and found zero.
import sys, os
iso, pack = sys.argv[1], sys.argv[2]
S = 2048; man = os.path.join(pack, 'disc_manifest.tsv')
lines = open(man, encoding='utf-8').read().split('\n')
def zero(path):   # the one byte value the whole file is made of, or None
    with open(path, 'rb') as f:
        v = f.read(1); f.seek(0)
        while True:
            b = f.read(1 << 20)
            if not b: return v[0] if v else None
            if b.count(v) != len(b): return None
out = []; cut = 0
for ln in lines:
    p = ln.split('\t')
    if p[0] == 'FILE' and int(p[3]) >= 1 << 20:          # (only files of 1 MB and up are worth leaving out)
        loc = os.path.join(pack, p[5])
        v = zero(loc) if os.path.isfile(loc) else None
        if v is not None:   # FILL <start sector> <bytes> <value>: disc_folder.cpp reads that value there without a file (our addition, 2026-12-25)
            os.remove(loc); cut += int(p[3]); out.append('FILL\t%s\t%s\t%d\t%s' % (p[2], p[3], v, p[4])); print('left out (all one byte, value %d):' % v, p[4], int(p[3]) >> 20, 'MB'); continue
    out.append(ln)
if cut: open(man, 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
# ---- proof
spans = []; total = 0
for ln in out:
    p = ln.split('\t')
    if p[0] == 'TOTAL_SECTORS': total = int(p[1]) * S
    elif p[0] == 'META': spans.append((int(p[1]) * S, int(p[2]) * S, os.path.join(pack, 'disc_meta.bin'), int(p[3])))
    elif p[0] == 'FILL': spans.append((int(p[1]) * S, int(p[2]), None, int(p[3])))
    elif p[0] == 'FILE' and int(p[3]) > 0: spans.append((int(p[2]) * S, int(p[3]), os.path.join(pack, p[5]), 0))
spans.sort(); bad = 0; pos = 0
if os.path.getsize(iso) != total: print('SIZE DIFFERS: disc', os.path.getsize(iso), 'pack says', total); bad += 1
def same_zero(f, a, b):
    global bad
    f.seek(a)
    while a < b:
        d = f.read(min(1 << 20, b - a))
        if not d: break
        if d.count(0) != len(d):
            if bad < 10: print('DISC HAS DATA THE PACK LACKS near byte', a, '(sector', a // S, ')')
            bad += 1; return
        a += len(d)
with open(iso, 'rb') as f:
    for start, ln, path, off in spans:
        if start > pos: same_zero(f, pos, start)
        if start < pos and bad < 10: print('SPANS OVERLAP at', start);
        f.seek(start)
        if path is None:
            left = ln
            while left:
                n = min(1 << 20, left); a = f.read(n)
                if a.count(bytes([off])) != n:
                    if bad < 10: print('FILL DIFFERS at', start + ln - left)
                    bad += 1; break
                left -= n
            pos = max(pos, start + ln); continue
        with open(path, 'rb') as g:
            g.seek(off); left = ln
            while left:
                n = min(1 << 20, left); a = f.read(n); b = g.read(n)
                if a != b:
                    if bad < 10: print('DIFFERENT:', path, 'at', ln - left)
                    bad += 1; break
                left -= n
        pos = max(pos, start + ln)
    same_zero(f, pos, total)
size = sum(os.path.getsize(os.path.join(r, x)) for r, _, fs in os.walk(pack) for x in fs)
print('disc file', os.path.getsize(iso) >> 20, 'MB -> pack', size >> 20, 'MB')
print('PACK OK: every byte the engine reads from the pack equals the disc file' if not bad else 'PACK NOT OK: %d differences' % bad)
sys.exit(1 if bad else 0)
