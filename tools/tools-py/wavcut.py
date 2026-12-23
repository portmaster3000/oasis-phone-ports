# Cuts from..to seconds out of a WAV with a fade in and a fade out (seconds), for a launcher's looping title music.
# Usage: wavcut.py in.wav from to fadein fadeout out.wav
import sys,wave,array
w=wave.open(sys.argv[1]); r=w.getframerate(); a=array.array('h'); a.frombytes(w.readframes(w.getnframes()))
f,t,fi,fo=map(float,sys.argv[2:6]); b=a[int(f*r)*2:int(t*r)*2]; n=len(b)//2; ni=int(fi*r); no=int(fo*r)
for i in range(ni):
    k=i/ni; b[2*i]=int(b[2*i]*k); b[2*i+1]=int(b[2*i+1]*k)
for i in range(no):
    k=i/no; j=n-1-i; b[2*j]=int(b[2*j]*k); b[2*j+1]=int(b[2*j+1]*k)
o=wave.open(sys.argv[6],'wb'); o.setnchannels(2); o.setsampwidth(2); o.setframerate(r); o.writeframes(b.tobytes()); print(sys.argv[6],round(n/r,1),'s')
