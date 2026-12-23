import java.awt.*; import java.awt.image.*; import java.io.File; import javax.imageio.ImageIO;
// Shrink.java in.png out.png divisor : a smaller copy for looking at a wide sheet in one go
public class Shrink { public static void main(String[] a) throws Exception { BufferedImage i = ImageIO.read(new File(a[0])); int d = Integer.parseInt(a[2]);
    BufferedImage o = new BufferedImage(i.getWidth() / d, i.getHeight() / d, BufferedImage.TYPE_INT_RGB); Graphics2D g = o.createGraphics();
    g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR); g.drawImage(i, 0, 0, o.getWidth(), o.getHeight(), null); ImageIO.write(o, "png", new File(a[1])); } }
