// Measures how a band of the picture moves between frames: for each pair (first frame, frame k) the whole-pixel shift (dx,dy) in
// [-R..R] that gives the smallest mean absolute difference, and that difference (0 = the same picture moved). Usage:
// WaterShift x0 y0 x1 y1 R a.png b.png c.png ...   (each later picture is compared with the FIRST and with the one BEFORE it)
import java.awt.image.BufferedImage; import javax.imageio.ImageIO; import java.io.File;
public class WaterShift { static int[][] g(String f,int x0,int y0,int x1,int y1,int R)throws Exception{BufferedImage b=ImageIO.read(new File(f));int[][] o=new int[y1-y0+2*R][x1-x0+2*R];
  for(int y=0;y<o.length;y++)for(int x=0;x<o[0].length;x++){int p=b.getRGB(x0-R+x,y0-R+y);o[y][x]=((p>>16&255)+(p>>8&255)+(p&255))/3;}return o;}
 static String best(int[][] a,int[][] b,int R){double bm=1e9;int bx=0,by=0;int h=a.length-2*R,w=a[0].length-2*R;double zero=0;
  for(int dy=-R;dy<=R;dy++)for(int dx=-R;dx<=R;dx++){long s=0;for(int y=0;y<h;y+=2)for(int x=0;x<w;x+=2)s+=Math.abs(a[R+y][R+x]-b[R+y+dy][R+x+dx]);double m=s/(double)(h*w/4);if(dx==0&&dy==0)zero=m;if(m<bm){bm=m;bx=dx;by=dy;}}
  return String.format("shift %+d,%+d diff %.2f (unshifted %.2f)",bx,by,bm,zero);}
 public static void main(String[] a)throws Exception{int x0=Integer.parseInt(a[0]),y0=Integer.parseInt(a[1]),x1=Integer.parseInt(a[2]),y1=Integer.parseInt(a[3]),R=Integer.parseInt(a[4]);
  int[][] first=g(a[5],x0,y0,x1,y1,R),prev=first;for(int i=6;i<a.length;i++){int[][] c=g(a[i],x0,y0,x1,y1,R);System.out.println(new File(a[i]).getName()+"  vs first: "+best(first,c,R)+"   vs before: "+best(prev,c,R));prev=c;}}}
