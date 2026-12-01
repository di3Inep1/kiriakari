using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabShrineBuilder {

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

    static Bitmap FlipHorizontal(Bitmap src) {
        var dst = new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
        for (int y = 0; y < src.Height; y++)
            for (int x = 0; x < src.Width; x++)
                dst.SetPixel(src.Width - 1 - x, y, src.GetPixel(x, y));
        return dst;
    }

    static void SaveTight(string inPath, string outPath) {
        using (var raw = new Bitmap(inPath))
        using (var tc = TightCrop(raw)) {
            tc.Save(outPath, ImageFormat.Png);
            Console.WriteLine(Path.GetFileName(outPath) + " -> " + tc.Width + "x" + tc.Height);
        }
    }

    static void SaveTightPairMirrored(string inPath, string outOrig, string outFlipped) {
        using (var raw = new Bitmap(inPath))
        using (var tc = TightCrop(raw))
        using (var fl = FlipHorizontal(tc)) {
            tc.Save(outOrig, ImageFormat.Png);
            fl.Save(outFlipped, ImageFormat.Png);
            Console.WriteLine(Path.GetFileName(outOrig) + " & " + Path.GetFileName(outFlipped) + " -> " + tc.Width + "x" + tc.Height);
        }
    }

    static void SavePairNormalized(string pUnlit, string pLit, string outUnlit, string outLit) {
        using (var rawU = new Bitmap(pUnlit))
        using (var rawL = new Bitmap(pLit))
        using (var tu = TightCrop(rawU))
        using (var tl = TightCrop(rawL)) {
            int w = Math.Max(tu.Width, tl.Width);
            int h = Math.Max(tu.Height, tl.Height);
            Action<Bitmap, string> write = (b, outP) => {
                using (var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb))
                using (var g = Graphics.FromImage(dst)) {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.PixelOffsetMode = PixelOffsetMode.Half;
                    g.DrawImage(b, (w - b.Width) / 2, h - b.Height, b.Width, b.Height);
                    dst.Save(outP, ImageFormat.Png);
                }
            };
            write(tu, outUnlit);
            write(tl, outLit);
            Console.WriteLine(Path.GetFileName(outUnlit) + " & " + Path.GetFileName(outLit) + " -> " + w + "x" + h);
        }
    }

    public static void BuildShrine(string contentDir) {
        string src = @"e:\jrpg\art-src\pixellab\ch3-shrine";

        // 1. Main Haiden building (pure 1:1 tight-cropped transparent pixel art!)
        SaveTight(Path.Combine(src, "shrine-haiden.png"), Path.Combine(contentDir, "pl-shrine-haiden.png"));

        // 2. Stateful Festival Lantern Altar (pixel-locked unlit <-> 4-flame lit pair!)
        SavePairNormalized(
            Path.Combine(src, "shrine-altar-unlit.png"),
            Path.Combine(src, "shrine-altar-lit.png"),
            Path.Combine(contentDir, "pl-shrine-altar-unlit.png"),
            Path.Combine(contentDir, "pl-shrine-altar-lit.png")
        );

        // 3. Landmark Shinto Props (pure 1:1 tight-cropped!)
        SaveTight(Path.Combine(src, "shrine-chozuya.png"), Path.Combine(contentDir, "pl-shrine-chozuya.png"));
        SaveTight(Path.Combine(src, "shrine-hokora.png"),  Path.Combine(contentDir, "pl-shrine-hokora.png"));
        SaveTight(Path.Combine(src, "shrine-ema.png"),     Path.Combine(contentDir, "pl-shrine-ema.png"));
        SaveTight(Path.Combine(src, "shrine-omikuji.png"), Path.Combine(contentDir, "pl-shrine-omikuji.png"));
        SaveTight(Path.Combine(src, "shrine-toro.png"),    Path.Combine(contentDir, "pl-shrine-toro.png"));

        // 4. Symmetric Inari Stone Fox Guardians (original faces left/west -> east side; flipped faces right/east -> west side!)
        SaveTightPairMirrored(
            Path.Combine(src, "shrine-fox.png"),
            Path.Combine(contentDir, "pl-shrine-fox-east.png"),
            Path.Combine(contentDir, "pl-shrine-fox-west.png")
        );

        // 5. Symmetric Moonlit Weeping Sakura Trees (shidarezakura) framing the Haiden & sanctuary groves!
        SaveTightPairMirrored(
            Path.Combine(src, "shrine-sakura-tree.png"),
            Path.Combine(contentDir, "pl-shrine-sakura-west.png"),
            Path.Combine(contentDir, "pl-shrine-sakura-east.png")
        );
    }
}
