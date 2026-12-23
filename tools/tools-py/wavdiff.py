# Cuts one sound out of a game's sound: writes (with - without) between two times as a WAV. The two files are the port's sound-chip
# output (PS2_DUMP_AUDIO) of two headless runs that are the same except for the button presses; the music is the same sample for sample
# in both (measured 2026-12-22: difference 0 away from the presses), so what is left is the menu sound alone.
# Usage: wavdiff.py with.wav without.wav from_s to_s out.wav
import sys,wave,array
a=wave.open(sys.argv[1]);b=wave.open(sys.argv[2]);t0=float(sys.argv[3]);t1=float(sys.argv[4]);r=a.getframerate()
a.setpos(int(t0*r));b.setpos(int(t0*r));n=int((t1-t0)*r)
x=array.array('h');x.frombytes(a.readframes(n));y=array.array('h');y.frombytes(b.readframes(n))
d=array.array('h',[max(-32768,min(32767,p-q)) for p,q in zip(x,y)])
o=wave.open(sys.argv[5],'wb');o.setnchannels(a.getnchannels());o.setsampwidth(2);o.setframerate(r);o.writeframes(d.tobytes());o.close()
print(sys.argv[5],len(d)//2,'samples, peak',max(abs(v) for v in d))
