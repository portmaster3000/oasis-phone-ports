# THE HERO LINK, PC side (2026-12-22). Reads the game running in OASiS PS2 on the phone, live, over the USB cable.
# READ ONLY: the protocol has no write request (oasis_bridge.cpp "THE HERO LINK" says why and how).
# Before use:  adb forward tcp:28012 localabstract:oasis-ps2-link
#   python oasis_link.py status              -> is a game running, frames so far, disc CRC
#   python oasis_link.py read 311340 2       -> words of PS2 memory, hex
#   python oasis_link.py rate 3112A0 16 300  -> read 16 words 300 times, print how fast the link is
import socket, struct, sys, time

class Link:
    def __init__(self, port=28012):
        self.s = socket.create_connection(('127.0.0.1', port), timeout=5)
        self.s.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    def _get(self, n):
        d = b''
        while len(d) < n:
            c = self.s.recv(n - len(d))
            if not c: raise IOError('the phone closed the link (is the app open? is adb forward set?)')
            d += c
        return d
    def read(self, addr, words=1):
        self.s.sendall(struct.pack('<II', addr, words))
        n = struct.unpack('<I', self._get(4))[0]
        return list(struct.unpack('<%dI' % n, self._get(4 * n))) if n else []
    def status(self):
        v = self.read(0xFFFFFFFF, 0)
        return {'running': bool(v[0]), 'frames': v[1], 'disc_crc': '%08X' % v[2]}
    def floats(self, addr, count=1):
        w = self.read(addr, count)
        return list(struct.unpack('<%df' % len(w), struct.pack('<%dI' % len(w), *w)))

if __name__ == '__main__':
    l = Link(); cmd = sys.argv[1] if len(sys.argv) > 1 else 'status'
    if cmd == 'status': print(l.status())
    elif cmd == 'read':
        a = int(sys.argv[2], 16); n = int(sys.argv[3]) if len(sys.argv) > 3 else 1
        w = l.read(a, n); print(' '.join('%08X' % x for x in w) if w else 'nothing (no game running, or outside memory)')
    elif cmd == 'rate':
        a = int(sys.argv[2], 16); n = int(sys.argv[3]); k = int(sys.argv[4])
        ts = []
        for _ in range(k):
            t = time.perf_counter(); l.read(a, n); ts.append((time.perf_counter() - t) * 1000)
        ts.sort(); print('%d reads of %d words: median %.2f ms, slowest %.2f ms, mean %.2f ms' % (k, n, ts[k // 2], ts[-1], sum(ts) / k))
