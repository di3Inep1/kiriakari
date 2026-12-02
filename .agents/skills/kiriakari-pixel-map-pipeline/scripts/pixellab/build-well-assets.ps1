$ErrorActionPreference = "Stop"
$cs = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class WellAssetsBuilder {
    static int Clamp(double v) { return v < 0 ? 0 : (v > 255 ? 255 : (int)Math.Round(v)); }

    static Bitmap TightCrop(Bitmap src) {
        int minX = src.Width, minY = src.Height, maxX = -1, maxY = -1;
        for (int y = 0; y < src.Height; y++)
            for (int x = 0; x < src.Width; x++)
                if (src.GetPixel(x, y).A > 20) {
                    if (x < minX) minX = x; if (y < minY) minY = y;
                    if (x > maxX) maxX = x; if (y > maxY) maxY = y;
                }
        var dst = new Bitmap(maxX - minX + 1, maxY - minY + 1, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(dst)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(src, new Rectangle(0, 0, dst.Width, dst.Height), new Rectangle(minX, minY, dst.Width, dst.Height), GraphicsUnit.Pixel);
        }
        return dst;
    }

    public static void Build(string contentDir, string iconPath, string previewOut) {
        string wellPath = Path.Combine(contentDir, "pl-town-well.png");
        using (var orig = new Bitmap(wellPath))
        using (var empty = new Bitmap(orig))
        using (var dry = new Bitmap(orig)) {
            int W = orig.Width, H = orig.Height; // 52x62, symmetry axis x <-> 51 - x

            // 1. Remove hanging side rope (x=36..38, y=23..30) and wooden bucket on right rim (x=29..42, y=29..44)
            //    by exact horizontal mirror of clean left half (x=9..22)!
            for (int y = 23; y <= 29; y++)
                for (int x = 35; x <= 39; x++) {
                    int mx = 51 - x;
                    empty.SetPixel(x, y, orig.GetPixel(mx, y));
                    dry.SetPixel(x, y, orig.GetPixel(mx, y));
                }
            for (int y = 30; y <= 44; y++) {
                for (int x = 29; x <= 42; x++) {
                    // Keep the outer dark edge/shadow and right wooden pillar cleanly by mirroring left counterpart!
                    int mx = 51 - x;
                    var mc = orig.GetPixel(mx, y);
                    empty.SetPixel(x, y, mc);
                    dry.SetPixel(x, y, mc);
                }
            }

            // 2. For pl-town-well-empty (present & 07.16): shorten snapped rope slightly below y=34 so it dangles frayed above the rainwater
            for (int y = 35; y <= 40; y++) {
                for (int x = 25; x <= 27; x++) {
                    var c = empty.GetPixel(x, y);
                    if (c.R > c.B + 12) {
                        // Replace rope segment with surrounding dark blue well water
                        var wc = empty.GetPixel(23, y);
                        empty.SetPixel(x, y, wc);
                    }
                }
            }

            // 3. For pl-town-well-dry (07.15 before storm): replace glistening blue well water inside bowl with dry dark earthy stone bottom,
            //    while keeping the taut center hemp rope intact going down to the wooden bucket at the bottom!
            for (int y = 32; y <= 41; y++) {
                for (int x = 13; x <= 38; x++) {
                    // Skip center rope column x=25..27 where rope wood tone lives
                    var c = dry.GetPixel(x, y);
                    if (x >= 25 && x <= 27 && c.R > c.B + 12) continue;
                    // Inside the recessed dark-blue water oval
                    bool isWater = (c.B > c.R + 6 && c.B < 120 && c.R < 70);
                    if (isWater) {
                        int n = ((x * 7 + y * 13) % 7) - 3;
                        int lum = (c.R + c.G + c.B) / 3;
                        // Warm dry dusky earth/pebble darkness (clearly dry, zero blue water shimmer!)
                        dry.SetPixel(x, y, Color.FromArgb(255,
                            Clamp(lum * 1.02 + 10 + n),
                            Clamp(lum * 0.86 + 5 + n),
                            Clamp(lum * 0.68 + 2)));
                    }
                }
            }

            empty.Save(Path.Combine(contentDir, "pl-town-well-empty.png"), ImageFormat.Png);
            dry.Save(Path.Combine(contentDir, "pl-town-well-dry.png"), ImageFormat.Png);
            Console.WriteLine("Built pl-town-well-empty.png & pl-town-well-dry.png (" + W + "x" + H + ")");

            // Build side-by-side 4x preview strip: [07.15 Dry] | [07.16/Present No Bucket] | [After Drawing Water + Bucket]
            int zoom = 4;
            using (var pv = new Bitmap((W * 3 + 24) * zoom, (H + 16) * zoom, PixelFormat.Format32bppArgb))
            using (var pg = Graphics.FromImage(pv)) {
                pg.InterpolationMode = InterpolationMode.NearestNeighbor;
                pg.PixelOffsetMode = PixelOffsetMode.Half;
                using (var bg = new SolidBrush(Color.FromArgb(255, 22, 28, 40))) pg.FillRectangle(bg, 0, 0, pv.Width, pv.Height);
                pg.DrawImage(dry,   6 * zoom,           8 * zoom, W * zoom, H * zoom);
                pg.DrawImage(empty, (W + 12) * zoom,    8 * zoom, W * zoom, H * zoom);
                pg.DrawImage(orig,  (W * 2 + 18) * zoom, 8 * zoom, W * zoom, H * zoom);
                pv.Save(previewOut, ImageFormat.Png);
            }
        }

        // 4. Update item-icons-48.png slot 9 (col 1, row 2 -> x=48, y=96) with wooden well bucket icon!
        string iconsPath = Path.Combine(contentDir, "item-icons-48.png");
        byte[] oldBytes = File.ReadAllBytes(iconsPath);
        using (var ms = new MemoryStream(oldBytes))
        using (var oldIcons = new Bitmap(ms))
        using (var rawIcon = new Bitmap(iconPath))
        using (var tight = TightCrop(rawIcon))
        using (var dst = new Bitmap(oldIcons.Width, oldIcons.Height, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(dst)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(oldIcons, 0, 0, oldIcons.Width, oldIcons.Height);
            g.CompositingMode = CompositingMode.SourceCopy;
            using (var clr = new SolidBrush(Color.Transparent)) g.FillRectangle(clr, 48, 96, 48, 48);
            g.CompositingMode = CompositingMode.SourceOver;
            g.DrawImage(tight, 48 + (48 - tight.Width) / 2, 96 + (48 - tight.Height) / 2, tight.Width, tight.Height);
            dst.Save(iconsPath, ImageFormat.Png);
            Console.WriteLine("item-icons-48.png updated slot 9 with wellBucket (" + tight.Width + "x" + tight.Height + ")");
        }
    }
}
"@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing
[WellAssetsBuilder]::Build(
    "e:\jrpg\godot\content",
    "e:\jrpg\art-src\pixellab\ch2\well-bucket-icon.png",
    "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\scratch\pl-well-states-preview.png"
)
