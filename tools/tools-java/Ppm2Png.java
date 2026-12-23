import java.awt.image.*; import java.io.*; import javax.imageio.ImageIO;
// Ppm2Png.java outdir in.ppm... : each binary PPM (P6) frame of our PC ports as a PNG of the same size and name
public class Ppm2Png { public static void main(String[] a) throws Exception { for (int k = 1; k < a.length; k++) { DataInputStream in = new DataInputStream(new BufferedInputStream(new FileInputStream(a[k])));
    String[] t = new String[4]; int n = 0; StringBuilder s = new StringBuilder(); while (n < 4) { int c = in.read(); if (c == '#') { while (in.read() != '\n'); continue; } if (Character.isWhitespace(c)) { if (s.length() > 0) { t[n++] = s.toString(); s.setLength(0); } } else s.append((char) c); }
    int w = Integer.parseInt(t[1]), h = Integer.parseInt(t[2]); byte[] d = new byte[w * h * 3]; in.readFully(d); BufferedImage o = new BufferedImage(w, h, BufferedImage.TYPE_INT_RGB);
    for (int i = 0; i < w * h; i++) o.setRGB(i % w, i / w, ((d[i*3] & 255) << 16) | ((d[i*3+1] & 255) << 8) | (d[i*3+2] & 255));
    String name = new File(a[k]).getName().replace(".ppm", ".png"); ImageIO.write(o, "png", new File(a[0], name)); System.out.println(name + " " + w + "x" + h); } } }
