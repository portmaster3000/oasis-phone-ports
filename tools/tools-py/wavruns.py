# Lists where two WAVs of the same length differ (the menu sounds, when the two runs differ only in button presses).
# Usage: wavruns.py with.wav without.wav [from seconds]
import sys,wave,array
def load(n):
    w=wave.open(n); a=array.array('h'); a.frombytes(w.readframes(w.getnframes())); return a
X=load(sys.argv[1]);B=load(sys.argv[2]);t0=float(sys.argv[3]) if len(sys.argv)>3 else 0
print('samples',len(X)//2,len(B)//2); n=min(len(X),len(B)); st=960*2; run=None
for i in range(int(t0*48000)*2,n-st,st):
    m=max(abs(X[j]-B[j]) for j in range(i,i+st,4)); t=i/2/48000
    if m>40:
        if run is None: run=[t,t,m]
        run[1]=t; run[2]=max(run[2],m)
    elif run and t-run[1]>0.15:
        print('differs %.2f..%.2f s (frames %d..%d) peak %d'%(run[0],run[1]+.02,run[0]*59.94,(run[1]+.02)*59.94,run[2])); run=None
if run: print('differs %.2f..%.2f (to end) peak %d'%(run[0],run[1],run[2]))
