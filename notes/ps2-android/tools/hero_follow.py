# Follow the hero live through the READ-ONLY link: python hero_follow.py <seconds> [hexaddr]
# Samples the position (3 floats at the address; FFX's Tidus: 311310, found by hero_scan.py) once per emulated frame
# and prints how many distinct frames were caught, the path's start, end and length. Proof that a PC program can
# track a phone game's hero frame by frame.
import struct, sys, time
from oasis_link import Link
secs = float(sys.argv[1]); addr = int(sys.argv[2], 16) if len(sys.argv) > 2 else 0x311310
l = Link(); rows = []; last = -1; t0 = time.time()
while time.time() - t0 < secs:
    f = l.status()['frames']
    if f == last: time.sleep(0.002); continue
    last = f; w = l.read(addr, 3); rows.append((f,) + struct.unpack('<3f', struct.pack('<3I', *w)))
n = len(rows); span = rows[-1][0] - rows[0][0] + 1
length = sum(((rows[i][1]-rows[i-1][1])**2 + (rows[i][3]-rows[i-1][3])**2) ** 0.5 for i in range(1, n))
print('%d samples over %d game frames (%.1f %% of frames caught)' % (n, span, 100.0 * n / span))
print('start %.2f %.2f %.2f   end %.2f %.2f %.2f   walked %.1f units' % (rows[0][1:] + rows[-1][1:] + (length,)))
moved = [r for i, r in enumerate(rows) if i and (r[1] != rows[i-1][1] or r[3] != rows[i-1][3])]
print('frames on which he moved: %d' % len(moved))
