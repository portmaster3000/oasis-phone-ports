# PINE client (the emulator's own small control protocol, pcsx2/PINE.cpp): READ ONLY here.
# usage: pine.py <hexaddr> [count]   -> reads 32-bit words from the running game's memory through adb forward tcp:28011
import socket, struct, sys, time
def read32(s, addr):
    s.sendall(struct.pack('<IBI', 9, 2, addr))          # size, opcode 2 = MsgRead32, address
    d = b''
    while len(d) < 9: 
        c = s.recv(9 - len(d))
        if not c: raise IOError('closed')
        d += c
    size, res, val = struct.unpack('<IBI', d)
    if res != 0: raise IOError('PINE answered FAIL')
    return val
s = socket.create_connection(('127.0.0.1', 28011), timeout=5)
a = int(sys.argv[1], 16); n = int(sys.argv[2]) if len(sys.argv) > 2 else 1
t = time.perf_counter()
vals = [read32(s, a + 4*i) for i in range(n)]
ms = (time.perf_counter() - t) * 1000
print(' '.join('%08X' % v for v in vals)); print('%d reads in %.1f ms (%.2f ms each)' % (n, ms, ms/n))
