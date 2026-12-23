# datafile.py   A game's phone data as ONE stream, for the app's own "Get game data" screen (DataSetup.kt), 2026-12-25.
# His order: "install like a game that was built for android": the app fetches its data itself instead of a hand copy over the cable.
#
#   datafile.py make  <game> <out folder> [part MB]   writes <game>.oasisdata.001, .002 ... (parts of at most 3.9 GB: a FAT32 stick's file limit is 4 GB)
#   datafile.py serve                         offers every game in packs\ to the phone over the home network, until Ctrl+C
#   datafile.py check <file.001> [...]        reads a made file back and checks every CRC
#
# What is in a stream (nothing is stored twice on the PC by "serve": it is made as it is sent):
#   launcher/...   the launcher's pictures, sounds and boot film, the same files push-launcher.sh copies
#   pack/...       the data pack (packs\<game>: disc_manifest.tsv, disc_meta.bin and the disc's own files; made and proven by pack-slim.py)
# Format, text lines ending in \n between the raw bytes:
#   OASISDATA 1 <game> <total bytes of all files>
#   F <size> <path>      then <size> bytes, then   C <crc32 of those bytes, 8 hex digits>
#   END <number of files>
# The CRC comes AFTER each file so the PC reads every file once only.
# "serve" answers only addresses of a home network (10.x, 172.16-31.x, 192.168.x) and only GET /data/<game>; it finds nothing else.
# The phone finds it with a broadcast on UDP port 47800 ("OASISDATA?" -> "OASISDATA 47801"); the data comes over TCP port 47801.
import glob, os, socket, sys, threading, zlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

T = 'D:/oasis-tools/android'
MOCK = 'C:/Users/dusti/Documents/minecraft mods code by ai/projects/ps2-android/mockups'
PART = 3900 * 1024 * 1024
UDP, TCP = 47800, 47801


def entries(game):
    """(path inside the app's files folder, file on this PC), launcher files first: as push-launcher.sh picks them."""
    out = []
    fr = f'{MOCK}/{game}-frames'
    for f in sorted(glob.glob(fr + '/frame_*.jpg')):
        out.append(('launcher/' + os.path.basename(f), f))
    for f in sorted(glob.glob(fr + '/*.png')):
        b = os.path.basename(f)
        if 'check' in b or '-4x3' in b or 'sheet' in b:
            continue
        out.append(('launcher/frame_' + b, f))
    for f in sorted(glob.glob(f'{T}/{game}-launcher-sounds/*.wav')):
        out.append(('launcher/' + os.path.basename(f), f))
    boot = f'{T}/boot/{game}-boot.mp4'
    if os.path.isfile(boot):
        out.append(('launcher/boot.mp4', boot))
    pack = f'{T}/packs/{game}'
    if not os.path.isfile(pack + '/disc_manifest.tsv'):
        raise SystemExit(f'no data pack for {game} in {pack}')
    for root, _, files in os.walk(pack):
        for n in sorted(files):
            p = os.path.join(root, n).replace('\\', '/')
            out.append(('pack/' + p[len(pack) + 1:], p))
    return out


def stream(game):
    """Yields the stream's bytes in pieces."""
    es = entries(game)
    yield f'OASISDATA 1 {game} {sum(os.path.getsize(p) for _, p in es)}\n'.encode()
    for rel, p in es:
        yield f'F {os.path.getsize(p)} {rel}\n'.encode()
        crc = 0
        with open(p, 'rb') as f:
            while True:
                b = f.read(1 << 20)
                if not b:
                    break
                crc = zlib.crc32(b, crc)
                yield b
        yield f'C {crc:08x}\n'.encode()
    yield f'END {len(es)}\n'.encode()


def make(game, outdir):
    os.makedirs(outdir, exist_ok=True)
    n, size, f, total = 1, 0, None, 0
    for b in stream(game):
        while b:
            if f is None:
                f = open(f'{outdir}/{game}.oasisdata.{n:03d}', 'wb')
            take = b[:PART - size]
            f.write(take); size += len(take); total += len(take); b = b[len(take):]
            if size == PART:
                f.close(); f = None; n += 1; size = 0
    if f:
        f.close()
    print(f'{game}: {total / 1048576:.0f} MB in {n if size else n - 1} part(s) -> {outdir}')


class Parts:
    """Several part files read as one."""
    def __init__(self, paths):
        self.paths, self.f = sorted(paths), None
    def read(self, n):
        out = b''
        while len(out) < n:
            if self.f is None:
                if not self.paths:
                    break
                self.f = open(self.paths.pop(0), 'rb')
            b = self.f.read(n - len(out))
            if not b:
                self.f.close(); self.f = None
                continue
            out += b
        return out
    def line(self):
        out = b''
        while not out.endswith(b'\n'):
            c = self.read(1)
            if not c:
                break
            out += c
        return out.decode().rstrip('\n')


def check(paths):
    s = Parts(paths)
    head = s.line().split(' ')
    assert head[0] == 'OASISDATA' and head[1] == '1', head
    files = 0
    while True:
        l = s.line()
        if l.startswith('END '):
            assert int(l[4:]) == files, (l, files)
            break
        k, size, rel = l.split(' ', 2)
        assert k == 'F', l
        left, crc = int(size), 0
        while left:
            b = s.read(min(left, 1 << 20))
            assert b, 'file ends early in ' + rel
            crc = zlib.crc32(b, crc); left -= len(b)
        assert s.line() == f'C {crc:08x}', 'CRC differs: ' + rel
        files += 1
    print(f'DATA FILE OK: {head[2]}, {files} files, {int(head[3]) / 1048576:.0f} MB')


def home(addr):
    a = addr.split('.')
    return len(a) == 4 and (a[0] == '10' or (a[0] == '192' and a[1] == '168') or (a[0] == '172' and 16 <= int(a[1]) <= 31))


class H(BaseHTTPRequestHandler):
    def do_GET(self):
        game = self.path[6:] if self.path.startswith('/data/') else ''
        if not home(self.client_address[0]) or not game.isalnum() or not os.path.isfile(f'{T}/packs/{game}/disc_manifest.tsv'):
            self.send_error(404); return
        print(f'sending {game} to {self.client_address[0]} ...', flush=True)
        self.send_response(200); self.send_header('Content-Type', 'application/octet-stream'); self.end_headers()
        try:
            for b in stream(game):
                self.wfile.write(b)
            print(f'{game}: sent', flush=True)
        except OSError as e:
            print(f'{game}: the phone stopped ({e})', flush=True)
    def log_message(self, *a):
        pass


def serve():
    def find():
        u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        u.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        u.bind(('', UDP))
        while True:
            d, a = u.recvfrom(64)
            if d.startswith(b'OASISDATA?') and home(a[0]):
                u.sendto(f'OASISDATA {TCP}'.encode(), a)
    threading.Thread(target=find, daemon=True).start()
    games = sorted(os.path.basename(os.path.dirname(p)) for p in glob.glob(f'{T}/packs/*/disc_manifest.tsv'))
    print('Game data for the phone, home network only. Games:', ' '.join(games))
    print('On the phone: open the game, "Get game data", "From my PC over Wi-Fi". Ctrl+C here stops it.', flush=True)
    ThreadingHTTPServer(('', TCP), H).serve_forever()


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[:1] == ['make'] and len(a) in (3, 4):
        if len(a) == 4:
            PART = int(a[3]) * 1024 * 1024   # part size in MB: 1900 for GitHub (2 GB a file at most)
        make(a[1], a[2])
    elif a[:1] == ['serve']:
        serve()
    elif a[:1] == ['check'] and len(a) > 1:
        check(a[1:])
    else:
        print(__doc__ or 'datafile.py make <game> <out folder> | serve | check <file.001> [...]')
