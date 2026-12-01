using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabChapter1Builder {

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
        for (int y = 0; y < src.Height; y++) {
            for (int x = 0; x < src.Width; x++) {
                if (src.GetPixel(x, y).A > 20) {
                    if (x < minX) minX = x;
                    if (y < minY) minY = y;
                    if (x > maxX) maxX = x;
                    if (y > maxY) maxY = y;
                }
            }
        }
        if (maxX < minX) return new Bitmap(src.Width, src.Height, PixelFormat.Format32bppArgb);
        return Crop(src, minX, minY, maxX - minX + 1, maxY - minY + 1);
    }

    static void SavePairNormalized(string pFull, string pEmpty, string outFull, string outEmpty, out int w, out int h) {
        using (var rawF = new Bitmap(pFull))
        using (var rawE = new Bitmap(pEmpty))
        using (var tf = TightCrop(rawF))
        using (var te = TightCrop(rawE)) {
            w = Math.Max(tf.Width, te.Width);
            h = Math.Max(tf.Height, te.Height);
            int localW = w;
            int localH = h;
            Action<Bitmap, string> write = (b, outP) => {
                using (var dst = new Bitmap(localW, localH, PixelFormat.Format32bppArgb))
                using (var g = Graphics.FromImage(dst)) {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.DrawImage(b, (localW - b.Width) / 2, localH - b.Height, b.Width, b.Height);
                    dst.Save(outP, ImageFormat.Png);
                }
            };
            write(tf, outFull);
            write(te, outEmpty);
        }
    }

    static Bitmap SaveTight(string inPath, string outPath) {
        using (var raw = new Bitmap(inPath)) {
            var tc = TightCrop(raw);
            tc.Save(outPath, ImageFormat.Png);
            return tc;
        }
    }

    // Soft organic alpha-feathered 32x32 botanical overlay tile (zero hard 32x32 square edges when stamped on Detail layer!)
    static Bitmap MakeFeatheredOverlayTile(Bitmap src, Color targetTint, double tintMix, double innerRadius, double outerRadius) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        // Compute src average RGB so we gently harmonize brightness with the underlying Wang terrain tile
        double sr = 0, sg = 0, sb = 0; int cnt = 0;
        for (int y = 0; y < 32; y++)
            for (int x = 0; x < 32; x++) {
                var c = src.GetPixel(x, y);
                if (c.A > 128) { sr += c.R; sg += c.G; sb += c.B; cnt++; }
            }
        double ar = cnt > 0 ? sr / cnt : targetTint.R;
        double ag = cnt > 0 ? sg / cnt : targetTint.G;
        double ab = cnt > 0 ? sb / cnt : targetTint.B;

        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                double dx = (x - 15.5) / 15.5;
                double dy = (y - 15.5) / 15.5;
                // Organic slightly uneven radius so edges never look like mathematical circles
                double wobble = 0.08 * Math.Sin(x * 0.7 + y * 0.4) + 0.06 * Math.Cos(x * 0.5 - y * 0.8);
                double d = Math.Sqrt(dx * dx + dy * dy) + wobble;
                if (d >= outerRadius) continue;
                double alphaF = d <= innerRadius ? 1.0 : Math.Max(0.0, 1.0 - (d - innerRadius) / (outerRadius - innerRadius));
                // Bayer-style dither threshold for authentic 32-bit crisp pixel edge instead of muddy semi-alpha!
                int bayer = ((x & 1) * 2 + (y & 1) * 3) % 4;
                if (alphaF < 0.18 || (alphaF < 0.78 && alphaF < (bayer + 0.5) / 4.2)) continue;
                var c = src.GetPixel(x, y);
                int nr = ClampByte(c.R + (targetTint.R - ar) * tintMix);
                int ng = ClampByte(c.G + (targetTint.G - ag) * tintMix);
                int nb = ClampByte(c.B + (targetTint.B - ab) * tintMix);
                int na = alphaF >= 0.72 ? 255 : (int)(alphaF * 255);
                dst.SetPixel(x, y, Color.FromArgb(na, nr, ng, nb));
            }
        }
        return dst;
    }

    // Extract ONLY the glistening water reflection + wet rim of a 32x32 puddle tile (transparent outer corners -> zero 32x32 square box!)
    static Bitmap MakeOrganicPuddleTile(Bitmap src) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                double dx = (x - 15.5) / 13.0;
                double dy = (y - 16.0) / 10.5;
                double wobble = 0.14 * Math.Sin(x * 0.55 + y * 0.35) + 0.10 * Math.Cos(x * 0.4 - y * 0.75);
                double d = Math.Sqrt(dx * dx + dy * dy) + wobble;
                if (d > 1.02) continue;
                var c = src.GetPixel(x, y);
                // Keep crisp pixel water core + subtle dark damp stone rim
                if (d < 0.78) {
                    int nr = ClampByte(c.R * 0.92 + 10);
                    int ng = ClampByte(c.G * 0.95 + 14);
                    int nb = ClampByte(c.B * 1.05 + 22);
                    dst.SetPixel(x, y, Color.FromArgb(228, nr, ng, nb));
                } else {
                    dst.SetPixel(x, y, Color.FromArgb(125, 16, 22, 36));
                }
            }
        }
        return dst;
    }

    static Color AvgTileColor(Bitmap sheet, int tx, int ty) {
        double r = 0, g = 0, b = 0; int n = 0;
        for (int y = ty; y < ty + 32; y++)
            for (int x = tx; x < tx + 32; x++) {
                var c = sheet.GetPixel(x, y);
                if (c.A > 128) { r += c.R; g += c.G; b += c.B; n++; }
            }
        return n > 0 ? Color.FromArgb(255, (int)(r / n), (int)(g / n), (int)(b / n)) : Color.FromArgb(255, 24, 52, 56);
    }

    static int ClampByte(double v) {
        if (v < 0) return 0;
        if (v > 255) return 255;
        return (int)Math.Round(v);
    }

    static void PaintCrispPixelKanji(Bitmap bmp, Rectangle panelRect, Color bgFill, Color textCol, string text, float fontSize) {
        using (var g = Graphics.FromImage(bmp)) {
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.SingleBitPerPixelGridFit;
            using (var br = new SolidBrush(bgFill)) {
                g.FillRectangle(br, panelRect);
            }
            var pfc = new System.Drawing.Text.PrivateFontCollection();
            pfc.AddFontFile(@"e:\jrpg\godot\content\KiriakariUI.ttf");
            using (var font = new Font(pfc.Families[0], fontSize, FontStyle.Bold, GraphicsUnit.Pixel))
            using (var tb = new SolidBrush(textCol))
            using (var sf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center }) {
                g.DrawString(text, font, tb, new RectangleF(panelRect.X, panelRect.Y, panelRect.Width, panelRect.Height), sf);
            }
        }
    }

    static Bitmap BuildDoorwayTile(Bitmap hCap, Bitmap stoneTile, bool leftJamb, bool rightJamb) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        int leftEnd = leftJamb ? 4 : 0;
        int rightStart = rightJamb ? 28 : 32;
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                if (y < 14) {
                    if (x < leftEnd || x >= rightStart) {
                        var c = hCap.GetPixel(Math.Min(x, hCap.Width - 1), Math.Min(y, hCap.Height - 1));
                        if ((leftJamb && x == 3) || (rightJamb && x == 28))
                            dst.SetPixel(x, y, Color.FromArgb(255, ClampByte(c.R * 0.42), ClampByte(c.G * 0.40), ClampByte(c.B * 0.38)));
                        else if ((leftJamb && x == 2) || (rightJamb && x == 29))
                            dst.SetPixel(x, y, Color.FromArgb(255, ClampByte(c.R * 1.10), ClampByte(c.G * 1.06), ClampByte(c.B * 0.98)));
                        else
                            dst.SetPixel(x, y, c);
                    } else {
                        int grain = ((x * 7 + y * 3) % 5) - 2;
                        Color sill;
                        if (y == 0)       sill = Color.FromArgb(255, 42, 27, 18);
                        else if (y <= 2)  sill = Color.FromArgb(255, ClampByte(144 + grain * 2), ClampByte(102 + grain * 2), ClampByte(66 + grain));
                        else if (y == 3)  sill = Color.FromArgb(255, 52, 34, 22);
                        else if (y == 4)  sill = Color.FromArgb(255, 84, 57, 38);
                        else if (y <= 7)  sill = Color.FromArgb(255, ClampByte(126 + grain * 2), ClampByte(88 + grain * 2), ClampByte(56 + grain));
                        else if (y == 8)  sill = Color.FromArgb(255, 48, 31, 20);
                        else if (y == 9)  sill = Color.FromArgb(255, 78, 52, 34);
                        else if (y <= 11) sill = Color.FromArgb(255, ClampByte(106 + grain * 2), ClampByte(73 + grain), ClampByte(47 + grain));
                        else if (y == 12) sill = Color.FromArgb(255, 40, 26, 18);
                        else              sill = Color.FromArgb(255, 24, 20, 24);
                        dst.SetPixel(x, y, sill);
                    }
                } else {
                    var sc = stoneTile.GetPixel(x, y);
                    double dy = (y - 14.0) / 17.0;
                    double cx = leftJamb && rightJamb ? 15.5 : (leftJamb ? 28.0 : 4.0);
                    double dx = Math.Abs(x - cx) / 28.0;
                    double spill = Math.Max(0.0, 1.0 - dy * 1.15) * Math.Max(0.0, 1.0 - dx * 0.55);
                    double r = sc.R * (0.94 - dy * 0.14) + spill * 46.0;
                    double gg = sc.G * (0.94 - dy * 0.14) + spill * 30.0;
                    double b = sc.B * (0.95 - dy * 0.10) + spill * 6.0;
                    if (y == 14) { r *= 0.68; gg *= 0.68; b *= 0.72; }
                    double edgeMix = 1.0;
                    if (leftJamb && x == 0) edgeMix = 0.25;
                    else if (leftJamb && x == 1) edgeMix = 0.62;
                    else if (rightJamb && x == 31) edgeMix = 0.25;
                    else if (rightJamb && x == 30) edgeMix = 0.62;
                    dst.SetPixel(x, y, Color.FromArgb(255,
                        ClampByte(voidCol.R + (r - voidCol.R) * edgeMix),
                        ClampByte(voidCol.G + (gg - voidCol.G) * edgeMix),
                        ClampByte(voidCol.B + (b - voidCol.B) * edgeMix)));
                }
            }
        }
        return dst;
    }

    static Bitmap BuildStoopFadeTile(Bitmap stoneTile, bool fadeLeft, bool fadeRight) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        int[,] bayer4 = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                double vy = Math.Max(0.0, 1.0 - (y + 1.0) / 23.0);
                double hx = 1.0;
                if (fadeLeft && x < 6) hx = Math.Min(hx, (x + 0.5) / 6.0);
                if (fadeRight && x > 25) hx = Math.Min(hx, (31.5 - x) / 6.0);
                double raw = vy * hx * 0.84;
                double dither = (bayer4[y & 3, x & 3] + 0.5) / 16.0;
                double q = raw <= 0.04 ? 0.0 : Math.Floor(raw * 4.0 + dither) / 4.0;
                q = Math.Max(0.0, Math.Min(0.82, q));
                var sc = stoneTile.GetPixel(x, y);
                dst.SetPixel(x, y, Color.FromArgb(255,
                    ClampByte(voidCol.R + (sc.R * 0.82 - voidCol.R) * q),
                    ClampByte(voidCol.G + (sc.G * 0.82 - voidCol.G) * q),
                    ClampByte(voidCol.B + (sc.B * 0.88 - voidCol.B) * q)));
            }
        }
        return dst;
    }

    public static void BuildChapter1(string contentDir, string scratchDir,
        int[][] wangStoneMap, int[][] wangBallastMap, int[][] wangForestMap)
    {
        string offSrc  = @"e:\jrpg\art-src\pixellab\station-office";
        string bkDir   = @"e:\jrpg\art-src\pixellab\preview-wave1\bk-extracted";
        string extSrc  = @"e:\jrpg\art-src\pixellab\station-exterior";
        string extSt   = @"e:\jrpg\art-src\pixellab\station-exterior\structural-tiles";
        string wildDir = @"e:\jrpg\art-src\pixellab\station-exterior\wild-v2";
        string gdDir   = Path.Combine(wildDir, "ground-details");

        // =========================================================================
        // PART 1: BUILD pl-office-tileset.png (256x128 = 8x4 of native 32x32 PixelLab tiles!)
        // =========================================================================
        using (var bkFloor0 = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_0.png")))
        using (var bkWallN  = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_1.png")))
        using (var bkWallW  = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_4.png")))
        using (var win1     = new Bitmap(Path.Combine(offSrc, "window1.png")))
        using (var win2     = new Bitmap(Path.Combine(offSrc, "window2.png")))
        using (var gsSheet  = new Bitmap(Path.Combine(wildDir, "wild_stone-sheet.png")))
        using (var offAtlas = new Bitmap(256, 128, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(offAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            using (var f0 = TightCrop(bkFloor0))
            using (var wn = TightCrop(bkWallN))
            using (var ww = TightCrop(bkWallW)) {
                // [0,0]: 32x32 native walnut floor planks; [1,0]: horizontal-flipped + row-offset variant at IDENTICAL brightness (no checkerboard!)
                using (var floorA = new Bitmap(32, 32, PixelFormat.Format32bppArgb))
                using (var fg = Graphics.FromImage(floorA)) {
                    fg.InterpolationMode = InterpolationMode.NearestNeighbor;
                    fg.DrawImage(f0, new Rectangle(0, 0, 32, f0.Height), new Rectangle(0, 0, Math.Min(32, f0.Width), f0.Height), GraphicsUnit.Pixel);
                    if (f0.Height < 32) fg.DrawImage(f0, new Rectangle(0, f0.Height, 32, 32 - f0.Height), new Rectangle(0, 2, Math.Min(32, f0.Width), 32 - f0.Height), GraphicsUnit.Pixel);
                    g.DrawImage(floorA, 0, 0, 32, 32);
                    // Subtle shifted plank grain variant for [1,0]
                    for (int y = 0; y < 32; y++)
                        for (int x = 0; x < 32; x++)
                            offAtlas.SetPixel(32 + x, y, floorA.GetPixel(31 - x, (y + 16) % 32));
                }

                // [0, 1..2]: 32x64 native vertical walnut north wall paneling
                g.DrawImage(wn, new Rectangle(0, 32, 32, Math.Min(64, wn.Height)), new Rectangle(0, 0, Math.Min(32, wn.Width), Math.Min(64, wn.Height)), GraphicsUnit.Pixel);
                if (wn.Height < 64) g.DrawImage(wn, new Rectangle(0, 32 + wn.Height, 32, 64 - wn.Height), new Rectangle(0, wn.Height - (64 - wn.Height), Math.Min(32, wn.Width), 64 - wn.Height), GraphicsUnit.Pixel);

                // [2..3, 0..1]: 64x64 native window1; [4..5, 0..1]: 64x64 native window2
                g.DrawImage(win1, 64, 0, 64, 64);
                g.DrawImage(win2, 128, 0, 64, 64);

                // [2, 2]: Midnight exterior void (#0b111e)
                using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 64, 64, 32, 32);

                // [3, 2]: Outdoor wet indigo-slate flagstone tile (all-upper tile from wild_stone Wang sheet!)
                for (int i = 0; i < wangStoneMap.Length; i++) {
                    if (wangStoneMap[i][0] == 15) {
                        g.DrawImage(gsSheet, new Rectangle(96, 64, 32, 32), new Rectangle(wangStoneMap[i][1], wangStoneMap[i][2], 32, 32), GraphicsUnit.Pixel);
                        break;
                    }
                }

                // Exact flush 14px room border beams, 14x14 corner posts & seamless 2-tile doorway sill + stoop fade!
                using (var hCap = Crop(wn, 0, 0, Math.Min(32, wn.Width), 14))
                using (var vCap = Crop(ww, 0, 12, Math.Min(14, ww.Width), 32))
                using (var stoneTile = Crop(offAtlas, 96, 64, 32, 32))
                using (var doorL = BuildDoorwayTile(hCap, stoneTile, true, false))
                using (var doorR = BuildDoorwayTile(hCap, stoneTile, false, true))
                using (var fadeL = BuildStoopFadeTile(stoneTile, true, false))
                using (var fadeR = BuildStoopFadeTile(stoneTile, false, true)) {
                    g.DrawImage(doorL, 128, 64, 32, 32);        // [4,2] Doorway left sill + warm stoop
                    g.DrawImage(doorR, 160, 64, 32, 32);        // [5,2] Doorway right sill + warm stoop
                    g.DrawImage(fadeL, 192, 64, 32, 32);        // [6,2] Stoop fade left
                    g.DrawImage(fadeR, 224, 64, 32, 32);        // [7,2] Stoop fade right

                    g.DrawImage(hCap, 0, 96 + 18, 32, 14);      // [0,3] Top beam (y=18..31)
                    g.DrawImage(hCap, 32, 96, 32, 14);          // [1,3] South beam (y=0..13)
                    g.DrawImage(vCap, 64 + 18, 96, 14, 32);     // [2,3] Left beam (x=18..31)
                    g.DrawImage(vCap, 96, 96, 14, 32);          // [3,3] Right beam (x=0..13)
                    g.DrawImage(hCap, new Rectangle(128 + 18, 96 + 18, 14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel); // NW
                    g.DrawImage(hCap, new Rectangle(160,      96 + 18, 14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel); // NE
                    g.DrawImage(hCap, new Rectangle(192 + 18, 96,      14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel); // SW
                    g.DrawImage(hCap, new Rectangle(224,      96,      14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel); // SE
                }
            }
            offAtlas.Save(Path.Combine(contentDir, "pl-office-tileset.png"), ImageFormat.Png);
        }

        // =========================================================================
        // PART 2: SAVE ALL 1:1 NATIVE PIXELLAB STATION-OFFICE PROPS & SCENERY!
        // =========================================================================
        SaveTight(Path.Combine(offSrc, "rug.png"), Path.Combine(contentDir, "pl-office-rug.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "doormat.png"), Path.Combine(contentDir, "pl-office-doormat.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "mail-shelf.png"), Path.Combine(contentDir, "pl-office-mail-shelf.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "coat-rack.png"), Path.Combine(contentDir, "pl-office-coat-rack.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "wall-lamp.png"), Path.Combine(contentDir, "pl-office-wall-lamp.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "landscape-painting.png"), Path.Combine(contentDir, "pl-office-painting.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "wall-clock.png"), Path.Combine(contentDir, "pl-office-clock.png")).Dispose();
        // Widen route signboard by +12px cleanly so all 3 crisp Kanji 霧灯線 fit without clipping!
        using (var rsRaw = new Bitmap(Path.Combine(offSrc, "route-map-kiriakari.png")))
        using (var rsTc = TightCrop(rsRaw))
        using (var rsWide = new Bitmap(rsTc.Width + 12, rsTc.Height, PixelFormat.Format32bppArgb))
        using (var rg = Graphics.FromImage(rsWide)) {
            rg.InterpolationMode = InterpolationMode.NearestNeighbor;
            int half = rsTc.Width / 2;
            rg.DrawImage(rsTc, new Rectangle(0, 0, half, rsTc.Height), new Rectangle(0, 0, half, rsTc.Height), GraphicsUnit.Pixel);
            rg.DrawImage(rsTc, new Rectangle(half, 0, 12, rsTc.Height), new Rectangle(half - 4, 0, 8, rsTc.Height), GraphicsUnit.Pixel);
            rg.DrawImage(rsTc, new Rectangle(half + 12, 0, rsTc.Width - half, rsTc.Height), new Rectangle(half, 0, rsTc.Width - half, rsTc.Height), GraphicsUnit.Pixel);
            PaintCrispPixelKanji(rsWide, new Rectangle(6, 9, rsWide.Width - 12, 15), Color.FromArgb(255, 232, 220, 196), Color.FromArgb(255, 34, 24, 20), "霧灯線", 11f);
            rsWide.Save(Path.Combine(contentDir, "pl-office-route-sign.png"), ImageFormat.Png);
        }
        SaveTight(Path.Combine(offSrc, "office_east_bench.png"), Path.Combine(contentDir, "pl-office-east-bench.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "duty-desk.png"), Path.Combine(contentDir, "pl-office-duty-desk.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "reception-counter.png"), Path.Combine(contentDir, "pl-office-counter.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "shoji-screen.png"), Path.Combine(contentDir, "pl-office-screen.png")).Dispose();
        using (var sb = SaveTight(Path.Combine(offSrc, "south-bench.png"), Path.Combine(contentDir, "pl-office-south-bench.png")))
        using (var sbFix = new Bitmap(sb)) {
            for (int y = sbFix.Height - 8; y < sbFix.Height; y++)
                for (int x = 0; x < sbFix.Width; x++) {
                    var c = sbFix.GetPixel(x, y);
                    if (c.A > 20 && c.R > 200 && c.G > 200 && c.B > 200) sbFix.SetPixel(x, y, Color.Transparent);
                }
            using (var sbOut = TightCrop(sbFix)) sbOut.Save(Path.Combine(contentDir, "pl-office-south-bench.png"), ImageFormat.Png);
        }
        SaveTight(Path.Combine(offSrc, "lighting-table.png"), Path.Combine(contentDir, "pl-office-lighting-table.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "wardrobe.png"), Path.Combine(contentDir, "pl-office-wardrobe.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "potted-plant.png"), Path.Combine(contentDir, "pl-office-plant.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "umbrella-stand.png"), Path.Combine(contentDir, "pl-office-umbrellas.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "sideboard-flowers.png"), Path.Combine(contentDir, "pl-office-sideboard.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "vintage-luggage.png"), Path.Combine(contentDir, "pl-office-luggage.png")).Dispose();

        int lw, lh, pw, ph;
        SavePairNormalized(Path.Combine(offSrc, "lantern-cabinet.png"), Path.Combine(offSrc, "lantern-cabinet-empty.png"),
            Path.Combine(contentDir, "pl-office-lantern-full.png"), Path.Combine(contentDir, "pl-office-lantern-empty.png"), out lw, out lh);
        SavePairNormalized(Path.Combine(offSrc, "parcel-shelf.png"), Path.Combine(offSrc, "parcel-shelf-empty.png"),
            Path.Combine(contentDir, "pl-office-parcel-full.png"), Path.Combine(contentDir, "pl-office-parcel-empty.png"), out pw, out ph);

        // =========================================================================
        // PART 3: BUILD UPGRADED pl-station-tileset.png (384x256 = 12x8 of native 32x32 tiles!)
        //   [0..3,  0..3]: wild_stone-sheet.png   (Chained Grass <-> Mossy-Ledge Wet Flagstones)
        //   [4..7,  0..3]: wild_ballast-sheet.png (Chained Grass <-> Dark Wet Slate Railway Ballast)
        //   [8..11, 0..3]: wild_dirt-sheet.png    (Chained Grass <-> Rainy Mountain Mossy Earth Trail)
        //   [0..3,  4..7]: wild_forest-sheet.png  (Chained Grass <-> Raised Mossy Cedar Forest Floor)
        //   [4..7,  4..7]: Structural 0°/90° tiles (rails, yellow curb, stairs, alpha-masked puddle!)
        //   [8..11, 4..7]: Retaining Wall Masonry (row 4) + Soft-Feathered Botanical Ground Details (rows 5..7)!
        // =========================================================================
        using (var gs = new Bitmap(Path.Combine(wildDir, "wild_stone-sheet.png")))
        using (var gb = new Bitmap(Path.Combine(wildDir, "wild_ballast-sheet.png")))
        using (var gd = new Bitmap(Path.Combine(wildDir, "wild_dirt-sheet.png")))
        using (var gf = new Bitmap(Path.Combine(wildDir, "wild_forest-sheet.png")))
        using (var stAtlas = new Bitmap(384, 256, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(stAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(gs,   0,   0, 128, 128);
            g.DrawImage(gb, 128,   0, 128, 128);
            // Gently cool & deepen warm brown dirt pixels in wild_dirt so wet soil harmonizes with the rainy midnight palette!
            using (var gdCool = new Bitmap(gd)) {
                for (int y = 0; y < gdCool.Height; y++) {
                    for (int x = 0; x < gdCool.Width; x++) {
                        var c = gdCool.GetPixel(x, y);
                        if (c.A > 20 && c.R > c.B + 8) {
                            int nr = ClampByte(c.R * 0.70);
                            int ng = ClampByte(c.G * 0.78 + 4);
                            int nb = ClampByte(c.B * 0.94 + 10);
                            gdCool.SetPixel(x, y, Color.FromArgb(c.A, nr, ng, nb));
                        }
                    }
                }
                g.DrawImage(gdCool, 256, 0, 128, 128);
            }
            g.DrawImage(gf,   0, 128, 128, 128);

            // Compute exact anchor grass & forest colors from wild_forest so ground details blend with zero seams!
            int grassX = 0, grassY = 0, forestX = 0, forestY = 0;
            for (int i = 0; i < wangForestMap.Length; i++) {
                if (wangForestMap[i][0] == 0)  { grassX = wangForestMap[i][1];  grassY = wangForestMap[i][2]; }
                if (wangForestMap[i][0] == 15) { forestX = wangForestMap[i][1]; forestY = wangForestMap[i][2]; }
            }
            Color grassTone  = AvgTileColor(gf, grassX, grassY);
            Color forestTone = AvgTileColor(gf, forestX, forestY);

            // Place 16 structural tiles into [4..7, 4..7]
            var stFiles = Directory.GetFiles(extSt, "*.png");
            Array.Sort(stFiles, StringComparer.Ordinal);
            foreach (var sf in stFiles) {
                string bn = Path.GetFileNameWithoutExtension(sf);
                int us = bn.LastIndexOf('_');
                int idx = int.Parse(bn.Substring(us + 1));
                if (idx >= 0 && idx < 16) {
                    using (var tb = new Bitmap(sf)) {
                        if (idx == 12) {
                            // [4, 7] -> Organic alpha-masked rain puddle overlay (zero 32x32 square box!)
                            using (var pud = MakeOrganicPuddleTile(tb)) {
                                g.DrawImage(pud, 128 + (idx % 4) * 32, 128 + (idx / 4) * 32, 32, 32);
                            }
                        } else {
                            g.DrawImage(tb, 128 + (idx % 4) * 32, 128 + (idx / 4) * 32, 32, 32);
                        }
                    }
                }
            }

            // Place 16 wild-v2/ground-details tiles into [8..11, 4..7]:
            //   tile_0..3  -> [8..11, 4]: FULL OPAQUE Mossy Stone Masonry Retaining Wall (row 14!)
            //   tile_4..7  -> [8..11, 5]: Feathered Botanical Grass Detail Overlays (wildflowers, pine needles, tufts, fern sprouts)
            //   tile_8..11 -> [8..11, 6]: Feathered Deep Forest Floor Detail Overlays (moss cushions, pine roots, mushrooms, twigs)
            //   tile_12..15-> [8..11, 7]: Wet flagstone accents (unused or subtle leaf accents)
            for (int idx = 0; idx < 16; idx++) {
                string p = Path.Combine(gdDir, "tile_" + idx + ".png");
                if (!File.Exists(p)) continue;
                int dx = 256 + (idx % 4) * 32;
                int dy = 128 + (idx / 4) * 32;
                using (var tb = new Bitmap(p)) {
                    if (idx < 4) {
                        // Retaining wall masonry: full crisp 32x32 tile + subtle 2px dark base shadow to ground into hillside grass
                        g.DrawImage(tb, dx, dy, 32, 32);
                    } else if (idx < 8) {
                        using (var ov = MakeFeatheredOverlayTile(tb, grassTone, 0.55, 0.52, 0.94)) {
                            g.DrawImage(ov, dx, dy, 32, 32);
                        }
                    } else if (idx < 12) {
                        using (var ov = MakeFeatheredOverlayTile(tb, forestTone, 0.45, 0.52, 0.94)) {
                            g.DrawImage(ov, dx, dy, 32, 32);
                        }
                    } else {
                        g.DrawImage(tb, dx, dy, 32, 32);
                    }
                }
            }
            stAtlas.Save(Path.Combine(contentDir, "pl-station-tileset.png"), ImageFormat.Png);
        }

        // =========================================================================
        // PART 4: SAVE ALL 1:1 NATIVE PIXELLAB STATION EXTERIOR BUILDINGS, PROPS & NEW VEGETATION!
        // =========================================================================
        using (var shRaw = new Bitmap(Path.Combine(extSrc, "station-house-ortho.png")))
        using (var shTc = TightCrop(shRaw))
        using (var shOut = new Bitmap(256, shTc.Height, PixelFormat.Format32bppArgb))
        using (var sg = Graphics.FromImage(shOut)) {
            sg.InterpolationMode = InterpolationMode.NearestNeighbor;
            sg.DrawImage(shTc, new Rectangle(12, 0, Math.Min(244, shTc.Width), shTc.Height), new Rectangle(0, 0, Math.Min(244, shTc.Width), shTc.Height), GraphicsUnit.Pixel);
            sg.DrawImage(shTc, new Rectangle(0, 0, 14, shTc.Height), new Rectangle(0, 0, 14, shTc.Height), GraphicsUnit.Pixel);
            PaintCrispPixelKanji(shOut, new Rectangle(124, 46, 40, 16), Color.FromArgb(255, 74, 46, 30), Color.FromArgb(255, 238, 214, 168), "霧灯駅", 11f);
            shOut.Save(Path.Combine(contentDir, "pl-station-house.png"), ImageFormat.Png);
        }

        SaveTight(Path.Combine(extSrc, "ext-railing-bay.png"), Path.Combine(contentDir, "pl-ext-railing.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-bench.png"), Path.Combine(contentDir, "pl-ext-bench.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-buffer.png"), Path.Combine(contentDir, "pl-ext-buffer.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-clock.png"), Path.Combine(contentDir, "pl-ext-clock.png")).Dispose();
        using (var es = SaveTight(Path.Combine(extSrc, "ext-sign.png"), Path.Combine(contentDir, "pl-ext-sign.png"))) {
            PaintCrispPixelKanji(es, new Rectangle((es.Width - 32) / 2, 16, 32, 16), Color.FromArgb(255, 230, 220, 198), Color.FromArgb(255, 28, 24, 22), "霧灯", 12f);
            es.Save(Path.Combine(contentDir, "pl-ext-sign.png"), ImageFormat.Png);
        }
        SaveTight(Path.Combine(extSrc, "ext-lantern.png"), Path.Combine(contentDir, "pl-ext-lantern.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-timetable.png"), Path.Combine(contentDir, "pl-ext-timetable.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-streetlamp.png"), Path.Combine(contentDir, "pl-ext-streetlamp.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-hydrangea.png"), Path.Combine(contentDir, "pl-ext-hydrangea.png")).Dispose();

        // NEW Multi-Variety Lush Rainy Mountain Vegetation & Boulders (ZERO orange specks!)
        SaveTight(Path.Combine(wildDir, "veg-cedar-tall.png"),     Path.Combine(contentDir, "pl-ext-cedar-tall.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-cypress-broad.png"),  Path.Combine(contentDir, "pl-ext-cypress.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-maple-night.png"),    Path.Combine(contentDir, "pl-ext-maple.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-pine-twin.png"),      Path.Combine(contentDir, "pl-ext-pine-twin.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-hydrangea-blue.png"), Path.Combine(contentDir, "pl-ext-hydrangea-blue.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-hydrangea-pale.png"), Path.Combine(contentDir, "pl-ext-hydrangea-pale.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-bush-wild.png"),      Path.Combine(contentDir, "pl-ext-bush.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-ferns-a.png"),        Path.Combine(contentDir, "pl-ext-fern-a.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-ferns-b.png"),        Path.Combine(contentDir, "pl-ext-fern-b.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-reeds-grass.png"),    Path.Combine(contentDir, "pl-ext-reeds.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-boulder-lg.png"),     Path.Combine(contentDir, "pl-ext-boulder.png")).Dispose();
        SaveTight(Path.Combine(wildDir, "veg-rocks-sm.png"),       Path.Combine(contentDir, "pl-ext-rocks.png")).Dispose();

        int cw, ch, gw, gh;
        SavePairNormalized(Path.Combine(extSrc, "ext-chest.png"), Path.Combine(extSrc, "ext-chest-open.png"),
            Path.Combine(contentDir, "pl-ext-chest-closed.png"), Path.Combine(contentDir, "pl-ext-chest-open.png"), out cw, out ch);
        SavePairNormalized(Path.Combine(extSrc, "ext-gate.png"), Path.Combine(extSrc, "ext-gate-open.png"),
            Path.Combine(contentDir, "pl-ext-gate-locked.png"), Path.Combine(contentDir, "pl-ext-gate-open.png"), out gw, out gh);

        // Space the 2 gate pillars out to exact 3-tile [22..24, 13] geometry (92px wide)
        using (var gl = new Bitmap(Path.Combine(contentDir, "pl-ext-gate-locked.png")))
        using (var go = new Bitmap(Path.Combine(contentDir, "pl-ext-gate-open.png"))) {
            int sw = gl.Width, sh = gl.Height;
            int outW = 92;
            using (var wl = new Bitmap(outW, sh, PixelFormat.Format32bppArgb))
            using (var wo = new Bitmap(outW, sh, PixelFormat.Format32bppArgb))
            using (var ggl = Graphics.FromImage(wl))
            using (var ggo = Graphics.FromImage(wo)) {
                ggl.InterpolationMode = InterpolationMode.NearestNeighbor;
                ggo.InterpolationMode = InterpolationMode.NearestNeighbor;
                int pilW = 19;
                ggl.DrawImage(gl, new Rectangle(2, 0, pilW, sh), new Rectangle(0, 0, pilW, sh), GraphicsUnit.Pixel);
                ggl.DrawImage(gl, new Rectangle(outW - 2 - pilW, 0, pilW, sh), new Rectangle(sw - pilW, 0, pilW, sh), GraphicsUnit.Pixel);
                ggo.DrawImage(go, new Rectangle(2, 0, pilW, sh), new Rectangle(0, 0, pilW, sh), GraphicsUnit.Pixel);
                ggo.DrawImage(go, new Rectangle(outW - 2 - pilW, 0, pilW, sh), new Rectangle(sw - pilW, 0, pilW, sh), GraphicsUnit.Pixel);
                int midSrcW = sw - pilW * 2;
                int midDstX = (outW - midSrcW) / 2;
                ggl.DrawImage(gl, new Rectangle(midDstX, 0, midSrcW, sh), new Rectangle(pilW, 0, midSrcW, sh), GraphicsUnit.Pixel);
                for (int x = 2 + pilW; x < midDstX + 2; x++)
                    for (int y = 0; y < sh; y++) wl.SetPixel(x, y, gl.GetPixel(pilW + 2, y));
                for (int x = midDstX + midSrcW - 2; x < outW - 2 - pilW; x++)
                    for (int y = 0; y < sh; y++) wl.SetPixel(x, y, gl.GetPixel(sw - pilW - 3, y));
                gl.Dispose(); go.Dispose();
                wl.Save(Path.Combine(contentDir, "pl-ext-gate-locked.png"), ImageFormat.Png);
                wo.Save(Path.Combine(contentDir, "pl-ext-gate-open.png"), ImageFormat.Png);
            }
        }
    }
}
