import java.awt.*; import java.awt.image.*; import java.io.File; import javax.imageio.ImageIO;
// Crop.java out.png scale in.png x y w h [in.png x y w h ...] : enlarged crops side by side (nearest pixel), for looking at a reported spot
public class Crop { public static void main(String[] a) throws Exception { int s = Integer.parseInt(a[1]), n = (a.length - 2) / 5, W = 0, H = 0;
    BufferedImage[] c = new BufferedImage[n];
    for (int i = 0; i < n; i++) { int k = 2 + i * 5; c[i] = ImageIO.read(new File(a[k])).getSubimage(Integer.parseInt(a[k+1]), Integer.parseInt(a[k+2]), Integer.parseInt(a[k+3]), Integer.parseInt(a[k+4])); W += c[i].getWidth() * s + 10; H = Math.max(H, c[i].getHeight() * s); }
    BufferedImage o = new BufferedImage(W, H, BufferedImage.TYPE_INT_RGB); Graphics2D g = o.createGraphics(); int x = 0;
    for (BufferedImage im : c) { g.drawImage(im, x, 0, im.getWidth() * s, im.getHeight() * s, null); x += im.getWidth() * s + 10; }
    ImageIO.write(o, "png", new File(a[0])); } }
