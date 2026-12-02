using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabPhase1SpritesBuilder {

    static Bitmap Crop(Bitmap src, int x, int y, int w, int h) {
        var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(dst)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(src, new Rectangle(0, 0, w, h), new Rectangle(x, y, w, h), GraphicsUnit.Pixel);
        }
        return dst;
    }

    static Bitmap TightCrop(Bitmap src) {
        int minX = src.Width, minY = src.Height, maxX = -1, maxY = -1;
        for (int y = 0; y < src.Height; y++)
            for (int x = 0; x < src.Width; x++)
                if (src.GetPixel(x, y).A > 20) {
                    if (x < minX) minX = x; if (y < minY) minY = y;
                    if (x > maxX) maxX = x; if (y > maxY) maxY = y;
                }
        if (maxX < minX) return new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
        return Crop(src, minX, minY, maxX - minX + 1, maxY - minY + 1);
    }

    static void SaveTight(string inPath, string outPath) {
        using (var raw = new Bitmap(inPath))
        using (var tc = TightCrop(raw)) {
            tc.Save(outPath, ImageFormat.Png);
            Console.WriteLine(Path.GetFileName(outPath) + " -> " + tc.Width + "x" + tc.Height);
        }
    }

    public static void BuildSpritesAndPortraits(string srcDir, string contentDir) {
        // 1. Tight-cropped 1:1 Phase 1 sprites
        SaveTight(Path.Combine(srcDir, "station-shed-ext-ortho.png"), Path.Combine(contentDir, "pl-ext-station-shed.png"));
        SaveTight(Path.Combine(srcDir, "mio-sit.png"),                Path.Combine(contentDir, "pl-mio-sit.png"));
        SaveTight(Path.Combine(srcDir, "ghost-miko-sit.png"),         Path.Combine(contentDir, "pl-ghost-miko-sit.png"));
        SaveTight(Path.Combine(srcDir, "shed-parcel.png"),            Path.Combine(contentDir, "pl-shed-parcel.png"));

        // 2. Backup original 4-col sprites.png & 2x2 portraits.png once so re-runs stay idempotent!
        string origSprites = Path.Combine(srcDir, "orig-sprites-4col.png");
        string origPortraits = Path.Combine(srcDir, "orig-portraits-2x2.png");
        string curSprites = Path.Combine(contentDir, "sprites.png");
        string curPortraits = Path.Combine(contentDir, "portraits.png");
        if (!File.Exists(origSprites)) File.Copy(curSprites, origSprites);
        if (!File.Exists(origPortraits)) File.Copy(curPortraits, origPortraits);

        // 3. Expand sprites.png to 180x224 (5 cols x 4 rows of 36x56):
        //    - Cols 0..3: original Mio, Shiori, Ren, Nagi centered 1:1 (zero scaling!)
        //    - Col 4: Asumi (south, west, east, north) scaled cleanly to 51px tall, bottomPad=2!
        using (var oldSp = new Bitmap(origSprites))
        using (var newSp = new Bitmap(180, 224, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(newSp)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            for (int col = 0; col < 4; col++) {
                for (int row = 0; row < 4; row++) {
                    g.DrawImage(oldSp,
                        new Rectangle(col * 36 + 4, row * 56, 28, 56),
                        new Rectangle(col * 28, row * 56, 28, 56),
                        GraphicsUnit.Pixel);
                }
            }
            string[] dirs = { "south", "west", "east", "north" };
            string rotDir = Path.Combine(srcDir, "asumi-char", "Idle", "rotations");
            for (int row = 0; row < 4; row++) {
                using (var raw = new Bitmap(Path.Combine(rotDir, dirs[row] + ".png")))
                using (var tc = TightCrop(raw)) {
                    double scale = Math.Min(32.0 / tc.Width, 51.0 / tc.Height);
                    int dw = (int)Math.Round(tc.Width * scale);
                    int dh = (int)Math.Round(tc.Height * scale);
                    int dx = 4 * 36 + (36 - dw) / 2;
                    int dy = row * 56 + (56 - 2 - dh);
                    g.DrawImage(tc, new Rectangle(dx, dy, dw, dh), new Rectangle(0, 0, tc.Width, tc.Height), GraphicsUnit.Pixel);
                }
            }
            newSp.Save(curSprites, ImageFormat.Png);
            Console.WriteLine("sprites.png -> 180x224 (5 cols x 4 rows of 36x56)");
        }

        // 4. Expand portraits.png to 384x256 (3 cols x 2 rows of 128x128):
        //    0=(0,0) Mio, 1=(1,0) Shiori, 2=(2,0) Ren, 3=(0,1) Nagi, 4=(1,1) Asumi
        using (var oldP = new Bitmap(origPortraits))
        using (var asumiP = new Bitmap(Path.Combine(srcDir, "asumi-portrait.png")))
        using (var newP = new Bitmap(384, 256, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(newP)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            using (var bg = new SolidBrush(Color.FromArgb(255, 14, 23, 34))) g.FillRectangle(bg, 0, 0, 384, 256);
            // Slot 0: Mio (old 0,0) -> new (0,0)
            g.DrawImage(oldP, new Rectangle(0, 0, 128, 128), new Rectangle(0, 0, 128, 128), GraphicsUnit.Pixel);
            // Slot 1: Shiori (old 1,0) -> new (1,0)
            g.DrawImage(oldP, new Rectangle(128, 0, 128, 128), new Rectangle(128, 0, 128, 128), GraphicsUnit.Pixel);
            // Slot 2: Ren (old 0,1) -> new (2,0)
            g.DrawImage(oldP, new Rectangle(256, 0, 128, 128), new Rectangle(0, 128, 128, 128), GraphicsUnit.Pixel);
            // Slot 3: Nagi (old 1,1) -> new (0,1)
            g.DrawImage(oldP, new Rectangle(0, 128, 128, 128), new Rectangle(128, 128, 128, 128), GraphicsUnit.Pixel);
            // Slot 4: Asumi -> new (1,1)
            g.DrawImage(asumiP, new Rectangle(128, 128, 128, 128), new Rectangle(0, 0, asumiP.Width, asumiP.Height), GraphicsUnit.Pixel);
            newP.Save(curPortraits, ImageFormat.Png);
            Console.WriteLine("portraits.png -> 384x256 (3 cols x 2 rows of 128x128)");
        }
    }
}
