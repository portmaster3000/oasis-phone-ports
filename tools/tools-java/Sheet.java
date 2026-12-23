import java.awt.*; import java.awt.image.*; import java.io.File; import javax.imageio.ImageIO;
// Sheet.java out.png cols divisor in.png... : several PNG pictures shrunk onto one sheet, each with its file name (for looking at a run in one go)
public class Sheet { public static void main(String[] a) throws Exception { int cols = Integer.parseInt(a[1]), d = Integer.parseInt(a[2]), n = a.length - 3;
    BufferedImage f = ImageIO.read(new File(a[3])); int w = f.getWidth() / d, h = f.getHeight() / d, rows = (n + cols - 1) / cols;
    BufferedImage o = new BufferedImage(w * cols, h * rows, BufferedImage.TYPE_INT_RGB); Graphics2D g = o.createGraphics();
    g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
    for (int i = 0; i < n; i++) { BufferedImage p = ImageIO.read(new File(a[3 + i])); int x = (i % cols) * w, y = (i / cols) * h; g.drawImage(p, x, y, w, h, null);
        g.setColor(Color.YELLOW); g.drawString(new File(a[3 + i]).getName(), x + 6, y + 14); }
    ImageIO.write(o, "png", new File(a[0])); } }
