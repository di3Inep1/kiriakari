using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabChapter2Builder {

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

    static Bitmap SaveTight(string inPath, string outPath) {
        using (var raw = new Bitmap(inPath)) {
            var tc = TightCrop(raw);
            tc.Save(outPath, ImageFormat.Png);
            return tc;
        }
    }

    static void SavePairNormalized(string pFull, string pEmpty, string outFull, string outEmpty) {
        using (var rawF = new Bitmap(pFull))
        using (var rawE = new Bitmap(pEmpty))
        using (var tf = TightCrop(rawF))
        using (var te = TightCrop(rawE)) {
            int w = Math.Max(tf.Width, te.Width);
            int h = Math.Max(tf.Height, te.Height);
            Action<Bitmap, string> write = (b, outP) => {
                using (var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb))
                using (var g = Graphics.FromImage(dst)) {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.DrawImage(b, (w - b.Width) / 2, h - b.Height, b.Width, b.Height);
                    dst.Save(outP, ImageFormat.Png);
                }
            };
            write(tf, outFull);
            write(te, outEmpty);
        }
    }

    static int ClampByte(double v) { return v < 0 ? 0 : (v > 255 ? 255 : (int)Math.Round(v)); }

    static Color AvgTileColor(Bitmap sheet, int tx, int ty) {
        double r = 0, g = 0, b = 0; int n = 0;
        for (int y = ty; y < ty + 32; y++)
            for (int x = tx; x < tx + 32; x++) {
                var c = sheet.GetPixel(x, y);
                if (c.A > 128) { r += c.R; g += c.G; b += c.B; n++; }
            }
        return n > 0 ? Color.FromArgb(255, (int)(r / n), (int)(g / n), (int)(b / n)) : Color.FromArgb(255, 24, 52, 56);
    }

    static Bitmap MakeFeatheredOverlayTile(Bitmap src, Color targetTint, double tintMix) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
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
                double dx = (x - 15.5) / 15.5, dy = (y - 15.5) / 15.5;
                double d = Math.Sqrt(dx * dx + dy * dy) + 0.08 * Math.Sin(x * 0.7 + y * 0.4) + 0.06 * Math.Cos(x * 0.5 - y * 0.8);
                if (d >= 0.94) continue;
                double aF = d <= 0.52 ? 1.0 : Math.Max(0.0, 1.0 - (d - 0.52) / 0.42);
                int bayer = ((x & 1) * 2 + (y & 1) * 3) % 4;
                if (aF < 0.18 || (aF < 0.78 && aF < (bayer + 0.5) / 4.2)) continue;
                var c = src.GetPixel(x, y);
                dst.SetPixel(x, y, Color.FromArgb(aF >= 0.72 ? 255 : (int)(aF * 255),
                    ClampByte(c.R + (targetTint.R - ar) * tintMix),
                    ClampByte(c.G + (targetTint.G - ag) * tintMix),
                    ClampByte(c.B + (targetTint.B - ab) * tintMix)));
            }
        }
        return dst;
    }

    static Bitmap MakeOrganicPuddleTile(Bitmap src) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++)
            for (int x = 0; x < 32; x++) {
                double dx = (x - 15.5) / 13.0, dy = (y - 16.0) / 10.5;
                double d = Math.Sqrt(dx * dx + dy * dy) + 0.14 * Math.Sin(x * 0.55 + y * 0.35) + 0.10 * Math.Cos(x * 0.4 - y * 0.75);
                if (d > 1.02) continue;
                var c = src.GetPixel(x, y);
                if (d < 0.78) dst.SetPixel(x, y, Color.FromArgb(228, ClampByte(c.R * 0.92 + 10), ClampByte(c.G * 0.95 + 14), ClampByte(c.B * 1.05 + 22)));
                else dst.SetPixel(x, y, Color.FromArgb(125, 16, 22, 36));
            }
        return dst;
    }

    static void PaintCrispPixelKanji(Bitmap bmp, Rectangle panelRect, Color bgFill, Color textCol, string text, float fontSize) {
        using (var g = Graphics.FromImage(bmp)) {
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.SingleBitPerPixelGridFit;
            using (var br = new SolidBrush(bgFill)) g.FillRectangle(br, panelRect);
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
                    double dx = Math.Abs(x - cx) / 18.0;
                    double spill = Math.Max(0.0, 1.0 - dy * 1.15) * Math.Max(0.0, 1.0 - dx * 0.65);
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

    public static void BuildChapter2(string contentDir, int[][] wangCobbleMap, int[][] wangForestMap) {
        string ch2     = @"e:\jrpg\art-src\pixellab\ch2";
        string ch2T    = Path.Combine(ch2, "tiles");
        string wildDir = @"e:\jrpg\art-src\pixellab\station-exterior\wild-v2";
        string gdDir   = Path.Combine(wildDir, "ground-details");
        string extSt   = @"e:\jrpg\art-src\pixellab\station-exterior\structural-tiles";
        string bkDir   = @"e:\jrpg\art-src\pixellab\preview-wave1\bk-extracted";
        string offSrc  = @"e:\jrpg\art-src\pixellab\station-office";

        // =========================================================================
        // 1. BUILD pl-town-tileset.png (384x256 = 12x8 of native 32x32 tiles!)
        //   [0..3,  0..3]: town_cobble-sheet.png (Chained Grass <-> Wet Town Stone Street)
        //   [4..7,  0..3]: town_canal-sheet.png  (Chained Midnight Canal Water <-> Mossy Stone Bank + Grass)
        //   [8..11, 0..3]: cooled wild_dirt-sheet.png (Chained Grass <-> Rainy Midnight Mountain Soil)
        //   [0..3,  4..7]: wild_forest-sheet.png (Chained Grass <-> Raised Mossy Cedar Forest Floor)
        //   [4..7,  4..7]: ch2/tiles/tile_0..15 (Footbridge deck [4..6,5], stone step [7,5], puddles/shimmer [4..7,6], stepping stone [5,7])
        //   [8..11, 4..7]: Feathered grass details [8..11,5], forest details [8..11,6], organic rain puddle [8,7], retaining walls [8..11,4]
        // =========================================================================
        using (var cb = new Bitmap(Path.Combine(ch2, "town_cobble-sheet.png")))
        using (var cn = new Bitmap(Path.Combine(ch2, "town_canal-sheet.png")))
        using (var gd = new Bitmap(Path.Combine(wildDir, "wild_dirt-sheet.png")))
        using (var gf = new Bitmap(Path.Combine(wildDir, "wild_forest-sheet.png")))
        using (var townAtlas = new Bitmap(384, 256, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(townAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(cb,   0,   0, 128, 128);
            g.DrawImage(cn, 128,   0, 128, 128);
            using (var gdCool = new Bitmap(gd)) {
                for (int y = 0; y < gdCool.Height; y++)
                    for (int x = 0; x < gdCool.Width; x++) {
                        var c = gdCool.GetPixel(x, y);
                        if (c.A > 20 && c.R > c.B + 8)
                            gdCool.SetPixel(x, y, Color.FromArgb(c.A, ClampByte(c.R * 0.70), ClampByte(c.G * 0.78 + 4), ClampByte(c.B * 0.94 + 10)));
                    }
                g.DrawImage(gdCool, 256, 0, 128, 128);
            }
            g.DrawImage(gf, 0, 128, 128, 128);

            // Place 16 ch2 tiles into [4..7, 4..7]
            for (int i = 0; i < 16; i++) {
                using (var tb = new Bitmap(Path.Combine(ch2T, "tile_" + i + ".png"))) {
                    g.DrawImage(tb, 128 + (i % 4) * 32, 128 + (i / 4) * 32, 32, 32);
                }
            }

            // Compute anchor grass & forest colors for seamless feathered details in [8..11, 4..7]
            int grassX = 0, grassY = 0, forestX = 0, forestY = 0;
            for (int i = 0; i < wangForestMap.Length; i++) {
                if (wangForestMap[i][0] == 0)  { grassX = wangForestMap[i][1];  grassY = wangForestMap[i][2]; }
                if (wangForestMap[i][0] == 15) { forestX = wangForestMap[i][1]; forestY = wangForestMap[i][2]; }
            }
            Color grassTone  = AvgTileColor(gf, grassX, grassY);
            Color forestTone = AvgTileColor(gf, forestX, forestY);
            for (int idx = 0; idx < 12; idx++) {
                using (var tb = new Bitmap(Path.Combine(gdDir, "tile_" + idx + ".png"))) {
                    int dx = 256 + (idx % 4) * 32, dy = 128 + (idx / 4) * 32;
                    if (idx < 4) g.DrawImage(tb, dx, dy, 32, 32);
                    else if (idx < 8) using (var ov = MakeFeatheredOverlayTile(tb, grassTone, 0.55)) g.DrawImage(ov, dx, dy, 32, 32);
                    else using (var ov = MakeFeatheredOverlayTile(tb, forestTone, 0.45)) g.DrawImage(ov, dx, dy, 32, 32);
                }
            }
            // [8, 7]: Organic alpha-masked rain puddle overlay for wet town cobblestone streets!
            var stFiles = Directory.GetFiles(extSt, "*_12.png");
            if (stFiles.Length > 0) {
                using (var pb = new Bitmap(stFiles[0]))
                using (var pud = MakeOrganicPuddleTile(pb)) {
                    g.DrawImage(pud, 256, 224, 32, 32);
                }
            }
            townAtlas.Save(Path.Combine(contentDir, "pl-town-tileset.png"), ImageFormat.Png);
        }

        // =========================================================================
        // 2. BUILD pl-workshop-tileset.png (256x128 = 8x4 of native 32x32 tiles!)
        //   [0,0]..[1,0]: Seamless warm walnut floor planks (matching station-office)
        //   [0,1..2]: Vertical walnut north wall paneling
        //   [2..3, 0..1]: 64x64 rain-streaked shop window (window1.png)
        //   [4..7, 0]: 4 crisp woven Japanese tatami tiles (ch2/tiles/tile_0..3.png!)
        //   [4,1]: workshop walnut floor plank w/ subtle wood shavings (tile_12)
        //   [2,2]: Midnight void (#0b111e)
        //   [3,2]: Outdoor wet town cobblestone threshold (all-upper from town_cobble!)
        //   [0..7, 3]: Exact flush 14px room border beams & 14x14 mitered corners
        // =========================================================================
        using (var bkFloor0 = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_0.png")))
        using (var bkWallN  = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_1.png")))
        using (var bkWallW  = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_4.png")))
        using (var wsWin    = new Bitmap(Path.Combine(ch2, "ws-window.png")))
        using (var cbSheet  = new Bitmap(Path.Combine(ch2, "town_cobble-sheet.png")))
        using (var wsAtlas  = new Bitmap(256, 128, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(wsAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            using (var f0 = TightCrop(bkFloor0))
            using (var wn = TightCrop(bkWallN))
            using (var ww = TightCrop(bkWallW)) {
                using (var floorA = new Bitmap(32, 32, PixelFormat.Format32bppArgb))
                using (var fg = Graphics.FromImage(floorA)) {
                    fg.InterpolationMode = InterpolationMode.NearestNeighbor;
                    fg.DrawImage(f0, new Rectangle(0, 0, 32, f0.Height), new Rectangle(0, 0, Math.Min(32, f0.Width), f0.Height), GraphicsUnit.Pixel);
                    if (f0.Height < 32) fg.DrawImage(f0, new Rectangle(0, f0.Height, 32, 32 - f0.Height), new Rectangle(0, 2, Math.Min(32, f0.Width), 32 - f0.Height), GraphicsUnit.Pixel);
                    g.DrawImage(floorA, 0, 0, 32, 32);
                    for (int y = 0; y < 32; y++)
                        for (int x = 0; x < 32; x++)
                            wsAtlas.SetPixel(32 + x, y, floorA.GetPixel(31 - x, (y + 16) % 32));
                }
                g.DrawImage(wn, new Rectangle(0, 32, 32, Math.Min(64, wn.Height)), new Rectangle(0, 0, Math.Min(32, wn.Width), Math.Min(64, wn.Height)), GraphicsUnit.Pixel);
                if (wn.Height < 64) g.DrawImage(wn, new Rectangle(0, 32 + wn.Height, 32, 64 - wn.Height), new Rectangle(0, wn.Height - (64 - wn.Height), Math.Min(32, wn.Width), 64 - wn.Height), GraphicsUnit.Pixel);
                g.DrawImage(wsWin, 64, 0, 64, 64);

                // [4..7, 0]: Crisp serene 2:1 Japanese shugijiki tatami mat halves (matching town-east-home!):
                //   [4,0]: Left half of 64x32 horizontal mat  | [5,0]: Right half of 64x32 horizontal mat
                //   [6,0]: Top half of 32x64 vertical mat     | [7,0]: Bottom half of 32x64 vertical mat
                for (int mode = 0; mode < 4; mode++) {
                    bool horiz = mode < 2;
                    int tx0 = 128 + mode * 32;
                    int tint = horiz ? 4 : -4;
                    for (int y = 0; y < 32; y++) {
                        for (int x = 0; x < 32; x++) {
                            bool onLongEdge = horiz ? (y == 0 || y == 31) : (x == 0 || x == 31);
                            bool onHeriBand = horiz ? (y == 1 || y == 30) : (x == 1 || x == 30);
                            bool onShortSeam = (mode == 0 && x == 0) || (mode == 1 && x == 31) || (mode == 2 && y == 0) || (mode == 3 && y == 31);
                            Color c;
                            if (onLongEdge) c = Color.FromArgb(255, 36, 54, 42);
                            else if (onHeriBand) {
                                int pat = ((x + y) & 1) == 0 ? 5 : -3;
                                c = Color.FromArgb(255, ClampByte(52 + pat), ClampByte(76 + pat), ClampByte(58 + pat));
                            } else if (onShortSeam) {
                                c = Color.FromArgb(255, 86, 102, 72);
                            } else {
                                int rib = horiz ? (x & 1) : (y & 1);
                                int cross = horiz ? ((y + (x / 6)) % 4 == 0 ? -4 : 0) : ((x + (y / 6)) % 4 == 0 ? -4 : 0);
                                int micro = (((x * 13 + y * 7) % 5) - 2);
                                int d = (rib == 0 ? 3 : -3) + cross + micro + tint;
                                c = Color.FromArgb(255, ClampByte(124 + d), ClampByte(138 + d), ClampByte(96 + d));
                            }
                            wsAtlas.SetPixel(tx0 + x, y, c);
                        }
                    }
                }
                // [4, 1]: Warm-matched walnut floorboard with subtle bright wood shavings (never a dark hole!)
                using (var wsF = new Bitmap(Path.Combine(ch2T, "tile_12.png")))
                using (var shavFloor = Crop(wsAtlas, 0, 0, 32, 32)) {
                    for (int y = 2; y < 30; y++) {
                        for (int x = 2; x < 30; x++) {
                            var sc = wsF.GetPixel(x, y);
                            int lum = (sc.R * 3 + sc.G * 4 + sc.B) / 8;
                            if (sc.A > 200 && lum > 108) {
                                // Blend bright cream wood-shaving curl pixels gently onto warm walnut plank
                                var fc = shavFloor.GetPixel(x, y);
                                shavFloor.SetPixel(x, y, Color.FromArgb(255,
                                    ClampByte(fc.R * 0.25 + sc.R * 0.85 + 28),
                                    ClampByte(fc.G * 0.25 + sc.G * 0.82 + 22),
                                    ClampByte(fc.B * 0.25 + sc.B * 0.72 + 12)));
                            }
                        }
                    }
                    g.DrawImage(shavFloor, 128, 32, 32, 32);
                }

                using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 64, 64, 32, 32);
                for (int i = 0; i < wangCobbleMap.Length; i++) {
                    if (wangCobbleMap[i][0] == 15) {
                        g.DrawImage(cbSheet, new Rectangle(96, 64, 32, 32), new Rectangle(wangCobbleMap[i][1], wangCobbleMap[i][2], 32, 32), GraphicsUnit.Pixel);
                        break;
                    }
                }

                using (var hCap = Crop(wn, 0, 0, Math.Min(32, wn.Width), 14))
                using (var vCap = Crop(ww, 0, 12, Math.Min(14, ww.Width), 32))
                using (var stoneTile = Crop(wsAtlas, 96, 64, 32, 32))
                using (var doorTile = BuildDoorwayTile(hCap, stoneTile, true, true))
                using (var stoopFade = BuildStoopFadeTile(stoneTile, true, true)) {
                    // [4,2]: Seamless grooved wooden threshold sill + warm-lit outdoor cobblestone stoop!
                    // [5,2]: Bayer-dithered outdoor stoop smoothly fading into midnight void!
                    g.DrawImage(doorTile,  128, 64, 32, 32);
                    g.DrawImage(stoopFade, 160, 64, 32, 32);

                    g.DrawImage(hCap, 0, 96 + 18, 32, 14);
                    g.DrawImage(hCap, 32, 96, 32, 14);
                    g.DrawImage(vCap, 64 + 18, 96, 14, 32);
                    g.DrawImage(vCap, 96, 96, 14, 32);
                    g.DrawImage(hCap, new Rectangle(128 + 18, 96 + 18, 14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel);
                    g.DrawImage(hCap, new Rectangle(160,      96 + 18, 14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel);
                    g.DrawImage(hCap, new Rectangle(192 + 18, 96,      14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel);
                    g.DrawImage(hCap, new Rectangle(224,      96,      14, 14), new Rectangle(0, 0, 14, 14), GraphicsUnit.Pixel);
                }
            }
            wsAtlas.Save(Path.Combine(contentDir, "pl-workshop-tileset.png"), ImageFormat.Png);
        }

        // =========================================================================
        // 3. COMPILE ALL 4 FULL-WIDTH TOWN BUILDINGS (1:1 NATIVE PIXELS!)
        // =========================================================================
        // NW: 凪家制灯铺 (224x144) with crisp 凪灯铺 wooden signboard above centered glowing doorway!
        using (var b1 = SaveTight(Path.Combine(ch2, "town-workshop-facade.png"), Path.Combine(contentDir, "pl-town-workshop-bldg.png"))) {
            PaintCrispPixelKanji(b1, new Rectangle((b1.Width - 48) / 2, 39, 48, 15), Color.FromArgb(255, 66, 40, 24), Color.FromArgb(255, 246, 224, 174), "凪灯铺", 11f);
            b1.Save(Path.Combine(contentDir, "pl-town-workshop-bldg.png"), ImageFormat.Png);
        }
        // NE: East House — extend cleanly to exact 224px (7 tiles) by seamlessly repeating a middle koshi lattice & roof bay!
        using (var rawE = new Bitmap(Path.Combine(ch2, "town-house-east.png")))
        using (var tcE = TightCrop(rawE))
        using (var wideE = new Bitmap(224, tcE.Height, PixelFormat.Format32bppArgb))
        using (var ge = Graphics.FromImage(wideE)) {
            ge.InterpolationMode = InterpolationMode.NearestNeighbor;
            int addW = 224 - tcE.Width;
            if (addW > 0) {
                int splitX = (int)(tcE.Width * 0.62);
                int sliceW = 24;
                ge.DrawImage(tcE, new Rectangle(0, 0, splitX, tcE.Height), new Rectangle(0, 0, splitX, tcE.Height), GraphicsUnit.Pixel);
                int curX = splitX;
                while (curX < splitX + addW) {
                    int take = Math.Min(sliceW, splitX + addW - curX);
                    ge.DrawImage(tcE, new Rectangle(curX, 0, take, tcE.Height), new Rectangle(splitX - sliceW, 0, take, tcE.Height), GraphicsUnit.Pixel);
                    curX += take;
                }
                ge.DrawImage(tcE, new Rectangle(splitX + addW, 0, tcE.Width - splitX, tcE.Height), new Rectangle(splitX, 0, tcE.Width - splitX, tcE.Height), GraphicsUnit.Pixel);
            } else {
                ge.DrawImage(tcE, 0, 0, Math.Min(224, tcE.Width), tcE.Height);
            }
            wideE.Save(Path.Combine(contentDir, "pl-town-house-east.png"), ImageFormat.Png);
        }
        // SW House (224x144): fill any small keyed-out plaster pockets inside the upper wall body with muted warm dark plaster!
        using (var rawSW = new Bitmap(Path.Combine(ch2, "town-house-sw.png")))
        using (var tcSW = TightCrop(rawSW)) {
            for (int y = 40; y < tcSW.Height - 16; y++)
                for (int x = 8; x < tcSW.Width - 8; x++)
                    if (tcSW.GetPixel(x, y).A < 20)
                        tcSW.SetPixel(x, y, Color.FromArgb(255, 66, 56, 48));
            tcSW.Save(Path.Combine(contentDir, "pl-town-house-sw.png"), ImageFormat.Png);
        }
        // SE House (192x144)
        SaveTight(Path.Combine(ch2, "town-house-se.png"), Path.Combine(contentDir, "pl-town-house-se.png")).Dispose();

        // =========================================================================
        // 4. SAVE ALL 1:1 TOWN & WORKSHOP PROPS + STATEFUL PAIRS!
        // =========================================================================
        SaveTight(Path.Combine(ch2, "town-well.png"),    Path.Combine(contentDir, "pl-town-well.png")).Dispose();
        SaveTight(Path.Combine(ch2, "town-notice.png"),  Path.Combine(contentDir, "pl-town-notice.png")).Dispose();
        SaveTight(Path.Combine(ch2, "town-lamp.png"),    Path.Combine(contentDir, "pl-town-lamp.png")).Dispose();
        SaveTight(Path.Combine(ch2, "town-torii.png"),   Path.Combine(contentDir, "pl-town-torii.png")).Dispose();
        SaveTight(Path.Combine(ch2, "town-crane.png"),   Path.Combine(contentDir, "pl-town-crane.png")).Dispose();
        SavePairNormalized(Path.Combine(ch2, "town-basket-full.png"), Path.Combine(ch2, "town-basket-empty.png"),
            Path.Combine(contentDir, "pl-town-basket-full.png"), Path.Combine(contentDir, "pl-town-basket-empty.png"));

        SavePairNormalized(Path.Combine(ch2, "ws-repair-broken.png"), Path.Combine(ch2, "ws-repair-fixed.png"),
            Path.Combine(contentDir, "pl-ws-repair-broken.png"), Path.Combine(contentDir, "pl-ws-repair-fixed.png"));
        SaveTight(Path.Combine(ch2, "ws-paste-bench.png"),   Path.Combine(contentDir, "pl-ws-paste-bench.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-pattern-desk.png"),  Path.Combine(contentDir, "pl-ws-pattern-desk.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-paper-shelf.png"),   Path.Combine(contentDir, "pl-ws-paper-shelf.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-drying-rack.png"),   Path.Combine(contentDir, "pl-ws-drying-rack.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-stool.png"),         Path.Combine(contentDir, "pl-ws-stool.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-paper-basket.png"),  Path.Combine(contentDir, "pl-ws-paper-basket.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-side-shelf.png"),    Path.Combine(contentDir, "pl-ws-side-shelf.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-pattern-board.png"), Path.Combine(contentDir, "pl-ws-pattern-board.png")).Dispose();
        SaveTight(Path.Combine(ch2, "ws-doormat.png"),       Path.Combine(contentDir, "pl-ws-doormat.png")).Dispose();
    }
}
