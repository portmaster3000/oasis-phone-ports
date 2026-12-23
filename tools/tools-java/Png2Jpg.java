import java.awt.image.*; import java.io.File; import javax.imageio.*; import javax.imageio.stream.*;
// Png2Jpg.java quality(0-1) in.png... : a .jpg beside each .png (for mock-up pages that carry their pictures inside the file)
public class Png2Jpg { public static void main(String[] a) throws Exception { float q = Float.parseFloat(a[0]); for (int k = 1; k < a.length; k++) { BufferedImage i = ImageIO.read(new File(a[k]));
    BufferedImage o = new BufferedImage(i.getWidth(), i.getHeight(), BufferedImage.TYPE_INT_RGB); o.getGraphics().drawImage(i, 0, 0, null);
    ImageWriter w = ImageIO.getImageWritersByFormatName("jpg").next(); ImageWriteParam p = w.getDefaultWriteParam(); p.setCompressionMode(ImageWriteParam.MODE_EXPLICIT); p.setCompressionQuality(q);
    try (ImageOutputStream s = ImageIO.createImageOutputStream(new File(a[k].replace(".png", ".jpg")))) { w.setOutput(s); w.write(null, new IIOImage(o, null, null), p); } w.dispose(); } } }
