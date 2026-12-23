# Prints the loudness (peak) of a WAV second by second, from..to, as one line of numbers: shows where music starts, stops and repeats.
# Usage: wavenv.py file.wav from to
import sys,wave,array
w=wave.open(sys.argv[1]); a=array.array('h'); a.frombytes(w.readframes(w.getnframes())); f=float(sys.argv[2]); t=float(sys.argv[3])
print('seconds',len(a)/2/48000)
out=[]
for s in range(int(f),int(min(t,len(a)/2/48000))):
    i=s*96000; out.append(max(abs(a[j]) for j in range(i,i+96000,16))//100)
print(' '.join(map(str,out)))
