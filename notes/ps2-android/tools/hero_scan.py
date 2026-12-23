# Find where the running game keeps the hero's position, by measurement (never by guess), through the READ-ONLY hero link.
# Method: snapshot all 32 MB of the game's memory, have the hero walked one way (held D-pad presses sent by key.sh, which
# refuses unless our game is in front), snapshot, walk the other way, snapshot. A position is a float that moved by a
# walking distance one way and came back the other way. Prints the candidates; the caller confirms by picture.
#   python hero_scan.py <keyA> <keyB>      e.g. 21 22 = D-pad left, right (Android key codes)
import struct, subprocess, sys, time
from oasis_link import Link
KEY = ['bash', 'D:/oasis-tools/android/key.sh']
def snap(l):
    out = []
    for a in range(0x100000, 0x2000000, 0x4000):   # 0x100000: below it is the PS2 kernel, no game data
        out.append(struct.pack('<4096I', *l.read(a, 4096)))
    return b''.join(out)
def press(k, n):
    for _ in range(n):
        if subprocess.run(KEY + [str(k)]).returncode != 0: sys.exit('STOPPED: our game is not in front')
def main():
    ka, kb = sys.argv[1], sys.argv[2]
    l = Link(); t = time.time(); s0 = snap(l); print('snapshot takes %.1f s' % (time.time() - t))
    press(ka, 4); time.sleep(0.5); s1 = snap(l)
    press(kb, 8); time.sleep(0.5); s2 = snap(l)
    f0 = struct.unpack('<%df' % (len(s0) // 4), s0); f1 = struct.unpack('<%df' % (len(s1) // 4), s1); f2 = struct.unpack('<%df' % (len(s2) // 4), s2)
    hits = []
    for i in range(len(f0)):
        a, b, c = f0[i], f1[i], f2[i]
        if a == b or not (abs(a) < 20000 and abs(b) < 20000 and abs(c) < 20000): continue
        d1, d2 = b - a, c - b
        # walked one way 4 presses, back 8: the second move is opposite and larger
        if 0.5 < abs(d1) < 400 and d1 * d2 < 0 and abs(d2) > abs(d1) * 1.2 and abs(d2) < abs(d1) * 4:
            hits.append((0x100000 + i * 4, a, b, c))
    print(len(hits), 'candidates')
    for h in hits[:60]: print('%08X  %10.3f %10.3f %10.3f' % h)
main()
