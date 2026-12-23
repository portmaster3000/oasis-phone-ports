import java.awt.*; import java.awt.image.*; import java.io.*; import java.nio.file.*; import javax.imageio.ImageIO;
// PpmSheet.java out.png cols in.ppm... : binary P6 pictures side by side at 2x with their file names (the PC runner's --frames-dir output)
public class PpmSheet { public static void main(String[] a) throws Exception { int cols = Integer.parseInt(a[1]), n = a.length - 2; BufferedImage o = null; Graphics2D g = null;
    for (int i = 0; i < n; i++) { byte[] b = Files.readAllBytes(Paths.get(a[i + 2])); int p = 0; String[] t = new String[4];
        for (int k = 0; k < 4; k++) { while (b[p] == ' ' || b[p] == '\n') p++; int s = p; while (b[p] != ' ' && b[p] != '\n') p++; t[k] = new String(b, s, p - s); } p++;
        int w = Integer.parseInt(t[1]), h = Integer.parseInt(t[2]); BufferedImage im = new BufferedImage(w, h, BufferedImage.TYPE_INT_RGB);
        for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) { int q = p + (y * w + x) * 3; im.setRGB(x, y, (b[q] & 255) << 16 | (b[q + 1] & 255) << 8 | (b[q + 2] & 255)); }
        if (o == null) { o = new BufferedImage(cols * (w * 2 + 6), ((n + cols - 1) / cols) * (h * 2 + 6), BufferedImage.TYPE_INT_RGB); g = o.createGraphics(); }
        int X = (i % cols) * (w * 2 + 6), Y = (i / cols) * (h * 2 + 6); g.drawImage(im, X, Y, w * 2, h * 2, null); g.setColor(Color.YELLOW); g.drawString(new File(a[i + 2]).getName(), X + 6, Y + 14); }
    ImageIO.write(o, "png", new File(a[0])); } }
