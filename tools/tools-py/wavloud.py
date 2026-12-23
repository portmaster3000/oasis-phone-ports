# Lists where sound starts in a WAV: loudness (RMS of 20 ms steps) from a start time, printing each run of steps above a floor.
# Usage: wavloud.py file.wav [from seconds] [floor, default 150]   (used 2026-12-22 to find FFX's menu sounds in a PS2_DUMP_AUDIO file)
import sys,wave,struct
w=wave.open(sys.argv[1]); r=w.getframerate(); c=w.getnchannels(); n=w.getnframes(); t0=float(sys.argv[2]) if len(sys.argv)>2 else 0; fl=float(sys.argv[3]) if len(sys.argv)>3 else 150
print('rate',r,'channels',c,'width',w.getsampwidth(),'seconds',round(n/r,2))
st=r//50; w.setpos(int(t0*r)); run=None; i=0
while True:
    d=w.readframes(st)
    if len(d)<st*c*2: break
    v=struct.unpack('<%dh'%(st*c),d); rms=(sum(x*x for x in v)/len(v))**.5; t=t0+i*0.02; i+=1
    if rms>fl:
        if run is None: run=[t,t,rms]
        run[1]=t; run[2]=max(run[2],rms)
    elif run and t-run[1]>0.12:
        print('sound %.2f s .. %.2f s (frames %d..%d) peak rms %d'%(run[0],run[1]+0.02,run[0]*59.94,(run[1]+0.02)*59.94,run[2])); run=None
if run: print('sound %.2f .. %.2f (to the end) peak %d'%(run[0],run[1],run[2]))
