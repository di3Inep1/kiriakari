using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabCh5Ch6Builder {
    static int Clamp(double v) { return v < 0 ? 0 : (v > 255 ? 255 : (int)Math.Round(v)); }
    static int Hash(int x, int y, int s) {
        unchecked {
            int h = x * 374761393 + y * 668265263 + s * 1442695041;
            h = (h ^ (h >> 13)) * 1274126177;
            return (h ^ (h >> 16)) & 0x7fffffff;
        }
    }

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

    static void SaveTight(string inPath, string outPath, bool flipX = false) {
        using (var raw = new Bitmap(inPath))
        using (var tc = TightCrop(raw)) {
            if (flipX) tc.RotateFlip(RotateFlipType.RotateNoneFlipX);
            tc.Save(outPath, ImageFormat.Png);
            Console.WriteLine(Path.GetFileName(outPath) + " -> " + tc.Width + "x" + tc.Height);
        }
    }

    static void SavePairNormalized(string pA, string pB, string outA, string outB) {
        using (var rawA = new Bitmap(pA))
        using (var rawB = new Bitmap(pB))
        using (var ta = TightCrop(rawA))
        using (var tb = TightCrop(rawB)) {
            int w = Math.Max(ta.Width, tb.Width);
            int h = Math.Max(ta.Height, tb.Height);
            Action<Bitmap, string> write = (b, outP) => {
                using (var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb))
                using (var g = Graphics.FromImage(dst)) {
                    g.InterpolationMode = InterpolationMode.NearestNeighbor;
                    g.PixelOffsetMode = PixelOffsetMode.Half;
                    g.DrawImage(b, (w - b.Width) / 2, h - b.Height, b.Width, b.Height);
                    dst.Save(outP, ImageFormat.Png);
                }
            };
            write(ta, outA);
            write(tb, outB);
            Console.WriteLine(Path.GetFileName(outA) + " & " + Path.GetFileName(outB) + " -> " + w + "x" + h);
        }
    }

    // =========================================================================
    // TOWER TILESET HELPERS (Gothic Slate Floor, Brass Medallion, Brick-Stone Wall)
    // =========================================================================
    static Bitmap BuildSlateFloor(int variant, bool darkBorder) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        // Ashlar interlocking flagstones (2 rows of 16px, staggered)
        for (int y = 0; y < 32; y++) {
            int row = y / 16;
            int ly = y % 16;
            int xShift = (row == 0) ? (variant == 0 ? 0 : 8) : (variant == 0 ? 16 : 24);
            for (int x = 0; x < 32; x++) {
                int sx = (x + xShift) % 32;
                int col = sx / 16;
                int lx = sx % 16;
                bool mortar = (ly == 0 || lx == 0);
                bool hi = (ly == 1 && lx > 0) || (lx == 1 && ly > 0);
                bool sh = (ly == 15 || lx == 15);
                int bHash = Hash(col + variant * 7, row + (darkBorder ? 31 : 3), 11) % 9 - 4;
                int n = (Hash(x, y, 5 + variant) % 7) - 3;
                double mul = darkBorder ? 0.80 : 1.0;
                int br = 44 + bHash + n, bg = 51 + bHash + n, bb = 65 + bHash + n;
                if (mortar) { br = 22; bg = 26; bb = 34; }
                else if (hi) { br += 10; bg += 11; bb += 13; }
                else if (sh) { br -= 9; bg -= 9; bb -= 10; }
                dst.SetPixel(x, y, Color.FromArgb(255, Clamp(br * mul), Clamp(bg * mul), Clamp(bb * mul)));
            }
        }
        return dst;
    }

    static Bitmap BuildGothicWall(int rowKind) {
        // rowKind: 0=Upper Cornice Ashlar, 1=Gothic Red-Brick + Stone Pilaster, 2=Carved Stone Dado, 3=Stone Plinth Baseboard
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                int n = (Hash(x, y, 41 + rowKind) % 7) - 3;
                if (rowKind == 0) {
                    // Upper weathered Gothic ashlar stones + dark crown cornice at y=0..4
                    if (y == 0 || y == 4) dst.SetPixel(x, y, Color.FromArgb(255, 20, 24, 32));
                    else if (y <= 3) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(66 + n), Clamp(72 + n), Clamp(86 + n)));
                    else {
                        int ly = (y - 5) % 9;
                        int lx = (x + (((y - 5) / 9) % 2) * 8) % 16;
                        bool mort = (ly == 0 || lx == 0);
                        int bh = Hash((x + (((y - 5) / 9) % 2) * 8) / 16, (y - 5) / 9, 9) % 10 - 5;
                        if (mort) dst.SetPixel(x, y, Color.FromArgb(255, 23, 27, 36));
                        else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(54 + bh + n), Clamp(60 + bh + n), Clamp(74 + bh + n)));
                    }
                } else if (rowKind == 1 || rowKind == 4) {
                    // Deep Meiji Western dark red-brick panel framed by vertical stone pilasters!
                    bool pilaster = (x < 4 || x >= 28);
                    if (pilaster) {
                        bool seam = (x == 0 || x == 3 || x == 28 || x == 31 || y % 8 == 0);
                        int v = seam ? 26 : ((x == 1 || x == 29) ? 74 : 58);
                        dst.SetPixel(x, y, Color.FromArgb(255, Clamp(v + n), Clamp(v + 4 + n), Clamp(v + 12 + n)));
                    } else if (rowKind == 4 && y >= 6 && y <= 28 && x >= 7 && x <= 24) {
                        // Recessed Gothic blind arch stonework
                        int dx = Math.Abs(x - 15);
                        int archTop = 6 + (dx * dx) / 14;
                        if (y < archTop) {
                            dst.SetPixel(x, y, Color.FromArgb(255, Clamp(64 + n), Clamp(36 + n), Clamp(36 + n)));
                        } else if (y == archTop || x == 7 || x == 24 || y == 28) {
                            dst.SetPixel(x, y, Color.FromArgb(255, 26, 26, 34));
                        } else {
                            int v = 42 + ((y % 8 == 0) ? -8 : 0) + n;
                            dst.SetPixel(x, y, Color.FromArgb(255, Clamp(v), Clamp(v + 4), Clamp(v + 12)));
                        }
                    } else {
                        int ly = y % 6;
                        int lx = (x + ((y / 6) % 2) * 5) % 10;
                        bool mort = (ly == 0 || lx == 0);
                        int bh = Hash((x + ((y / 6) % 2) * 5) / 10, y / 6, 17) % 12 - 6;
                        if (mort) dst.SetPixel(x, y, Color.FromArgb(255, 32, 22, 24));
                        else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(76 + bh + n), Clamp(40 + bh / 2 + n), Clamp(38 + bh / 2 + n)));
                    }
                } else if (rowKind == 2) {
                    // Mid-lower carved stone molding rail (y=0..4) + dark ashlar lower wall
                    if (y == 0 || y == 4) dst.SetPixel(x, y, Color.FromArgb(255, 22, 26, 34));
                    else if (y <= 3) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(78 + n), Clamp(82 + n), Clamp(94 + n)));
                    else {
                        int ly = (y - 5) % 9;
                        int lx = (x + (((y - 5) / 9) % 2) * 8) % 16;
                        bool mort = (ly == 0 || lx == 0);
                        int bh = Hash((x + (((y - 5) / 9) % 2) * 8) / 16, (y - 5) / 9, 23) % 8 - 4;
                        if (mort) dst.SetPixel(x, y, Color.FromArgb(255, 20, 24, 32));
                        else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(48 + bh + n), Clamp(54 + bh + n), Clamp(66 + bh + n)));
                    }
                } else {
                    // Lower heavy stone plinth & baseboard (y=24..31 darker plinth)
                    if (y == 23 || y == 31) dst.SetPixel(x, y, Color.FromArgb(255, 18, 22, 30));
                    else if (y == 24) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(68 + n), Clamp(72 + n), Clamp(84 + n)));
                    else if (y > 24) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(34 + n), Clamp(38 + n), Clamp(48 + n)));
                    else {
                        int ly = y % 8;
                        int lx = (x + ((y / 8) % 2) * 8) % 16;
                        bool mort = (ly == 0 || lx == 0);
                        if (mort) dst.SetPixel(x, y, Color.FromArgb(255, 20, 24, 32));
                        else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(46 + n), Clamp(52 + n), Clamp(64 + n)));
                    }
                }
            }
        }
        return dst;
    }

    static Bitmap BuildBrassInlayOverlay(Bitmap floorBase, int cxOff, int cyOff) {
        // Draws a crisp inlaid antique-brass octagonal clockwork floor ring spanning a 3x3 region (96x96 -> center 48,48)!
        var dst = new Bitmap(floorBase);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                double dx = (cxOff * 32 + x) - 47.5;
                double dy = (cyOff * 32 + y) - 47.5;
                double r = Math.Sqrt(dx * dx + dy * dy);
                double ang = Math.Atan2(dy, dx);
                bool outerRing = (r >= 37.5 && r <= 40.5);
                bool innerRing = (r >= 17.5 && r <= 19.5);
                bool rimShade  = (r >= 36.2 && r <= 41.8) || (r >= 16.3 && r <= 20.8);
                // 12 radial clock-hour spokes between inner and outer brass ring!
                double sector = ((ang + Math.PI) / (Math.PI / 6.0));
                double frac = Math.Abs(sector - Math.Round(sector));
                bool spoke = (r > 19.5 && r < 37.5 && frac * r < 0.95);
                bool hub = (r <= 4.5);
                if (outerRing || innerRing || spoke || hub) {
                    int glint = ((x + y) % 3 == 0) ? 16 : 0;
                    dst.SetPixel(x, y, Color.FromArgb(255, Clamp(158 + glint), Clamp(124 + glint), Clamp(66 + glint / 2)));
                } else if (rimShade) {
                    var c = dst.GetPixel(x, y);
                    dst.SetPixel(x, y, Color.FromArgb(255, Clamp(c.R * 0.62), Clamp(c.G * 0.62), Clamp(c.B * 0.65)));
                }
            }
        }
        return dst;
    }

    static Bitmap BuildStoneCapH() {
        var dst = new Bitmap(32, 14, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 14; y++) {
            for (int x = 0; x < 32; x++) {
                int n = (Hash(x, y, 71) % 7) - 3;
                bool edge = (y == 0 || y == 13 || (x == 0 && y > 1 && y < 12) || (x == 16 && y > 1 && y < 12));
                if (edge) dst.SetPixel(x, y, Color.FromArgb(255, 22, 26, 36));
                else if (y <= 2) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(88 + n), Clamp(94 + n), Clamp(110 + n)));
                else if (y >= 11) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(44 + n), Clamp(49 + n), Clamp(60 + n)));
                else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(66 + n), Clamp(72 + n), Clamp(86 + n)));
            }
        }
        return dst;
    }

    static Bitmap BuildStoneCapV() {
        var dst = new Bitmap(14, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 14; x++) {
                int n = (Hash(x, y, 73) % 7) - 3;
                bool edge = (x == 0 || x == 13 || (y == 0 && x > 1 && x < 12) || (y == 16 && x > 1 && x < 12));
                if (edge) dst.SetPixel(x, y, Color.FromArgb(255, 22, 26, 36));
                else if (x <= 2) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(84 + n), Clamp(90 + n), Clamp(106 + n)));
                else if (x >= 11) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(44 + n), Clamp(49 + n), Clamp(60 + n)));
                else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(66 + n), Clamp(72 + n), Clamp(86 + n)));
            }
        }
        return dst;
    }

    static Bitmap BuildTowerDoorway(Bitmap hCap, Bitmap outdoorStone) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                if (y < 14) {
                    if (x < 4 || x >= 28) {
                        var c = hCap.GetPixel(x, y);
                        dst.SetPixel(x, y, (x == 3 || x == 28) ? Color.FromArgb(255, 20, 24, 34) : c);
                    } else {
                        int n = (Hash(x, y, 81) % 5) - 2;
                        Color s = (y == 0 || y == 13) ? Color.FromArgb(255, 24, 28, 38)
                            : ((y == 4 || y == 9) ? Color.FromArgb(255, 38, 42, 54)
                            : Color.FromArgb(255, Clamp(78 + n), Clamp(84 + n), Clamp(98 + n)));
                        dst.SetPixel(x, y, s);
                    }
                } else {
                    var sc = outdoorStone.GetPixel(x, y);
                    double dy = (y - 14.0) / 17.0;
                    double spill = Math.Max(0.0, 1.0 - dy * 1.15);
                    double edgeMix = (x == 0 || x == 31) ? 0.25 : ((x == 1 || x == 30) ? 0.62 : 1.0);
                    double r = sc.R * 0.92 + spill * 36.0;
                    double g = sc.G * 0.92 + spill * 26.0;
                    double b = sc.B * 0.96 + spill * 10.0;
                    dst.SetPixel(x, y, Color.FromArgb(255,
                        Clamp(voidCol.R + (r - voidCol.R) * edgeMix),
                        Clamp(voidCol.G + (g - voidCol.G) * edgeMix),
                        Clamp(voidCol.B + (b - voidCol.B) * edgeMix)));
                }
            }
        }
        return dst;
    }

    static Bitmap BuildStoopFade(Bitmap stoneTile) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        int[,] bayer4 = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } };
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                double vy = Math.Max(0.0, 1.0 - (y + 1.0) / 23.0);
                double hx = 1.0;
                if (x < 6) hx = Math.Min(hx, (x + 0.5) / 6.0);
                if (x > 25) hx = Math.Min(hx, (31.5 - x) / 6.0);
                double raw = vy * hx * 0.84;
                double dither = (bayer4[y & 3, x & 3] + 0.5) / 16.0;
                double q = raw <= 0.04 ? 0.0 : Math.Floor(raw * 4.0 + dither) / 4.0;
                q = Math.Max(0.0, Math.Min(0.82, q));
                var sc = stoneTile.GetPixel(x, y);
                dst.SetPixel(x, y, Color.FromArgb(255,
                    Clamp(voidCol.R + (sc.R * 0.82 - voidCol.R) * q),
                    Clamp(voidCol.G + (sc.G * 0.82 - voidCol.G) * q),
                    Clamp(voidCol.B + (sc.B * 0.88 - voidCol.B) * q)));
            }
        }
        return dst;
    }

    // =========================================================================
    // RIVER TILESET HELPERS (Bridge Flagstones, Vermilion Railings, Mist Water, Mossy Embankments)
    // =========================================================================
    static Bitmap BuildBridgeStone(int kind) {
        // kind: 0=DeckA, 1=DeckB, 2=NorthEdgeShadow, 3=SouthEdgeLip, 4=PierPaving, 5=PierCurbL, 6=PierCurbR, 7=CenterRunner
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            int row = y / 8;
            int ly = y % 8;
            int xShift = (row % 2 == 0) ? (kind == 1 ? 8 : 0) : (kind == 1 ? 0 : 8);
            for (int x = 0; x < 32; x++) {
                int sx = (x + xShift) % 16;
                int col = (x + xShift) / 16;
                bool mort = (ly == 0 || sx == 0);
                int bh = Hash(col + kind * 5, row, 101) % 9 - 4;
                int n = (Hash(x, y, 107 + kind) % 5) - 2;
                int r = 74 + bh + n, g = 82 + bh + n, b = 96 + bh + n;
                if (mort) { r = 36; g = 42; b = 54; }
                else if (ly == 1) { r += 8; g += 8; b += 10; }
                else if (ly == 7) { r -= 7; g -= 7; b -= 7; }

                if (kind == 2 && y < 7) { r = Clamp(r * 0.72); g = Clamp(g * 0.72); b = Clamp(b * 0.78); }
                else if (kind == 3 && y >= 27) { r = Clamp(r * 0.82); g = Clamp(g * 0.82); b = Clamp(b * 0.86); }
                else if (kind == 7 && (y == 14 || y == 15 || y == 16 || y == 17)) {
                    r = Clamp(r * 1.10 + 4); g = Clamp(g * 1.06 + 2); b = Clamp(b * 0.98);
                }
                if (kind == 5 && x < 6) {
                    bool edge = (x == 0 || x == 5 || y % 8 == 0);
                    r = edge ? 30 : 92 + n; g = edge ? 36 : 98 + n; b = edge ? 48 : 112 + n;
                } else if (kind == 6 && x >= 26) {
                    bool edge = (x == 31 || x == 26 || y % 8 == 0);
                    r = edge ? 30 : 92 + n; g = edge ? 36 : 98 + n; b = edge ? 48 : 112 + n;
                }
                dst.SetPixel(x, y, Color.FromArgb(255, Clamp(r), Clamp(g), Clamp(b)));
            }
        }
        return dst;
    }

    static Bitmap BuildRiverWater(int kind) {
        // kind: 0=MidA, 1=MidB, 2=NorthBankShadow, 3=SouthBankLap
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                double wave = Math.Sin((x + kind * 11) * 0.35 + y * 0.45) * 4.0 + Math.Cos((x - y * 1.5) * 0.25) * 3.0;
                int n = (Hash(x, y, 201 + kind) % 5) - 2;
                double r = 16 + wave * 0.4 + n;
                double g = 36 + wave * 0.7 + n;
                double b = 64 + wave * 1.1 + n;
                // Subtle horizontal moonlight shimmer flecks
                if ((Hash(x / 3, y, 211 + kind) % 29) == 0 && (y % 4 == 1)) {
                    r += 16; g += 26; b += 34;
                }
                if (kind == 2 && y < 10) {
                    double f = 0.55 + 0.45 * (y / 10.0);
                    r *= f; g *= f; b *= f;
                } else if (kind == 3 && y >= 24) {
                    double f = 0.70 + 0.30 * ((31 - y) / 7.0);
                    r *= f; g *= f; b *= f;
                    if (y == 30 && (x % 5 < 3)) { r += 18; g += 24; b += 30; }
                }
                dst.SetPixel(x, y, Color.FromArgb(255, Clamp(r), Clamp(g), Clamp(b)));
            }
        }
        return dst;
    }

    static Bitmap BuildBridgeRailing(Bitmap waterBg, Bitmap deckBg, bool isNorth, bool withPost) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                int n = (Hash(x, y, 301 + (isNorth ? 0 : 10)) % 5) - 2;
                if (isNorth) {
                    // Top 0..7: dark river water behind bridge; 8..13: top vermilion rail; 14..18: open gap over stone; 19..23: lower rail; 24..31: stone curb!
                    if (y < 7) {
                        dst.SetPixel(x, y, waterBg.GetPixel(x, y));
                    } else if (y >= 24) {
                        // Carved stone parapet coping meeting the bridge deck cleanly
                        bool seam = (y == 24 || y == 31 || x == 0 || x == 16);
                        int v = seam ? 32 : ((y == 25) ? 98 : 76);
                        dst.SetPixel(x, y, Color.FromArgb(255, Clamp(v + n), Clamp(v + 6 + n), Clamp(v + 18 + n)));
                    } else {
                        bool post = withPost && x >= 12 && x <= 19;
                        bool topRail = (y >= 8 && y <= 13);
                        bool lowRail = (y >= 18 && y <= 21);
                        if (post) {
                            bool pe = (x == 12 || x == 19 || y == 7);
                            if (pe) dst.SetPixel(x, y, Color.FromArgb(255, 28, 16, 16));
                            else if (y <= 9) dst.SetPixel(x, y, Color.FromArgb(255, 198, 162, 86)); // Antique brass cap band
                            else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(118 + n), Clamp(44 + n), Clamp(36 + n)));
                        } else if (topRail || lowRail) {
                            bool re = (y == 8 || y == 13 || y == 18 || y == 21);
                            if (re) dst.SetPixel(x, y, Color.FromArgb(255, 34, 16, 16));
                            else if (y == 9 || y == 19) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(148 + n), Clamp(56 + n), Clamp(44 + n)));
                            else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(112 + n), Clamp(40 + n), Clamp(34 + n)));
                        } else {
                            // Open space between rails shows dark river water!
                            var wc = waterBg.GetPixel(x, y);
                            dst.SetPixel(x, y, Color.FromArgb(255, Clamp(wc.R * 0.8), Clamp(wc.G * 0.8), Clamp(wc.B * 0.85)));
                        }
                    }
                } else {
                    // South parapet (row 13): 0..5 stone deck lip; 6..11 top vermilion rail; 12..15 gap; 16..19 lower rail; 20..26 stone parapet wall; 27..31 dark river water!
                    if (y >= 26) {
                        var wc = waterBg.GetPixel(x, y);
                        dst.SetPixel(x, y, Color.FromArgb(255, Clamp(wc.R * 0.72), Clamp(wc.G * 0.72), Clamp(wc.B * 0.80)));
                    } else if (y < 6) {
                        var dc = deckBg.GetPixel(x, y);
                        dst.SetPixel(x, y, dc);
                    } else if (y >= 20) {
                        bool seam = (y == 20 || y == 25 || x == 0 || x == 16);
                        int v = seam ? 26 : ((y == 21) ? 84 : 58);
                        dst.SetPixel(x, y, Color.FromArgb(255, Clamp(v + n), Clamp(v + 5 + n), Clamp(v + 15 + n)));
                    } else {
                        bool post = withPost && x >= 12 && x <= 19;
                        bool topRail = (y >= 6 && y <= 11);
                        bool lowRail = (y >= 15 && y <= 18);
                        if (post) {
                            bool pe = (x == 12 || x == 19 || y == 5);
                            if (pe) dst.SetPixel(x, y, Color.FromArgb(255, 28, 16, 16));
                            else if (y <= 7) dst.SetPixel(x, y, Color.FromArgb(255, 198, 162, 86));
                            else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(118 + n), Clamp(44 + n), Clamp(36 + n)));
                        } else if (topRail || lowRail) {
                            bool re = (y == 6 || y == 11 || y == 15 || y == 18);
                            if (re) dst.SetPixel(x, y, Color.FromArgb(255, 34, 16, 16));
                            else if (y == 7 || y == 16) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(148 + n), Clamp(56 + n), Clamp(44 + n)));
                            else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(112 + n), Clamp(40 + n), Clamp(34 + n)));
                        } else {
                            var dc = deckBg.GetPixel(x, y);
                            dst.SetPixel(x, y, Color.FromArgb(255, Clamp(dc.R * 0.65), Clamp(dc.G * 0.65), Clamp(dc.B * 0.72)));
                        }
                    }
                }
            }
        }
        return dst;
    }

    static Bitmap BuildEmbankment(Bitmap grassBase, Bitmap waterBase, bool isNorth, int variant) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                int n = (Hash(x, y, 401 + variant * 13) % 7) - 3;
                if (isNorth) {
                    // Row 5: top 0..11 meadow grass with mossy overhang edge -> 12..29 weathered wet stone retaining wall -> 30..31 water edge
                    int grassEnd = 10 + ((Hash(x / 3, 1, 409 + variant) % 3));
                    if (y < grassEnd) {
                        var gc = grassBase.GetPixel(x, y);
                        dst.SetPixel(x, y, gc);
                    } else if (y == grassEnd) {
                        dst.SetPixel(x, y, Color.FromArgb(255, 22, 36, 30));
                    } else if (y >= 29) {
                        var wc = waterBase.GetPixel(x, y);
                        dst.SetPixel(x, y, Color.FromArgb(255, Clamp(wc.R * 0.72), Clamp(wc.G * 0.78), Clamp(wc.B * 0.85)));
                    } else {
                        int ly = (y - 11) % 6;
                        int lx = (x + (((y - 11) / 6) % 2) * 6 + variant * 4) % 12;
                        bool mort = (ly == 0 || lx == 0);
                        int bh = Hash((x + variant * 5) / 12, (y - 11) / 6, 419) % 10 - 5;
                        bool moss = (y <= 15 && (Hash(x, y, 421) % 3 == 0));
                        if (mort) dst.SetPixel(x, y, Color.FromArgb(255, 22, 26, 34));
                        else if (moss) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(44 + n), Clamp(68 + n), Clamp(46 + n)));
                        else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(56 + bh + n), Clamp(62 + bh + n), Clamp(74 + bh + n)));
                    }
                } else {
                    // Row 16: top 0..2 water lap -> 3..14 mossy stone embankment lip -> 15..31 seamless meadow grass!
                    int stoneEnd = 13 + ((Hash(x / 3, 2, 431 + variant) % 3));
                    if (y < 2) {
                        var wc = waterBase.GetPixel(x, y);
                        dst.SetPixel(x, y, wc);
                    } else if (y <= stoneEnd) {
                        int ly = (y - 2) % 6;
                        int lx = (x + (((y - 2) / 6) % 2) * 6 + variant * 4) % 12;
                        bool mort = (y == 2 || y == stoneEnd || ly == 0 || lx == 0);
                        bool moss = (y >= stoneEnd - 3 && (Hash(x, y, 433) % 3 == 0));
                        if (mort) dst.SetPixel(x, y, Color.FromArgb(255, 22, 28, 34));
                        else if (moss) dst.SetPixel(x, y, Color.FromArgb(255, Clamp(42 + n), Clamp(66 + n), Clamp(46 + n)));
                        else dst.SetPixel(x, y, Color.FromArgb(255, Clamp(66 + n), Clamp(72 + n), Clamp(86 + n)));
                    } else {
                        dst.SetPixel(x, y, grassBase.GetPixel(x, y));
                    }
                }
            }
        }
        return dst;
    }

    public static void BuildAll(string towerSrc, string riverSrc, string contentDir) {
        // =====================================================================
        // 1. BUILD pl-tower-tileset.png (256x160 = 8x5 of 32x32)
        // =====================================================================
        using (var townAt = new Bitmap(Path.Combine(contentDir, "pl-town-tileset.png")))
        using (var outdoorStone = Crop(townAt, 0, 96, 32, 32))
        using (var roseWin = new Bitmap(Path.Combine(towerSrc, "tower-rose-window.png")))
        using (var tAtlas = new Bitmap(256, 160, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(tAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            using (var fl0 = BuildSlateFloor(0, false))
            using (var fl1 = BuildSlateFloor(1, false))
            using (var flD = BuildSlateFloor(0, true)) {
                g.DrawImage(fl0, 0, 0, 32, 32);   // [0,0] Slate Floor A
                g.DrawImage(fl1, 32, 0, 32, 32);  // [1,0] Slate Floor B
                g.DrawImage(flD, 64, 0, 32, 32);  // [2,0] Dark Border Slate

                // 3x3 Ornate Inlaid Brass Clockwork Floor Medallion:
                // Row 0 cols 3..5 = top row (0..2, 0); Row 2 cols 2..4 = mid row (0..2, 1); Row 2 cols 5..7 = bot row (0..2, 2)!
                for (int mx = 0; mx < 3; mx++) {
                    using (var t = BuildBrassInlayOverlay(fl0, mx, 0)) g.DrawImage(t, (3 + mx) * 32, 0, 32, 32);
                    using (var m = BuildBrassInlayOverlay(fl0, mx, 1)) g.DrawImage(m, (2 + mx) * 32, 64, 32, 32);
                    using (var b = BuildBrassInlayOverlay(fl0, mx, 2)) g.DrawImage(b, (5 + mx) * 32, 64, 32, 32);
                }
            }

            // Gothic North Chamber Walls (rows 1..4 of tower room)
            using (var w0 = BuildGothicWall(0)) g.DrawImage(w0, 0,   32, 32, 32);  // [0,1] Upper cornice ashlar
            using (var w1 = BuildGothicWall(1)) g.DrawImage(w1, 32,  32, 32, 32);  // [1,1] Gothic dark red-brick + stone pilasters
            using (var w2 = BuildGothicWall(2)) g.DrawImage(w2, 64,  32, 32, 32);  // [2,1] Mid stone dado + ashlar
            using (var w3 = BuildGothicWall(3)) g.DrawImage(w3, 96,  32, 32, 32);  // [3,1] Lower stone plinth baseboard
            using (var w4 = BuildGothicWall(4)) g.DrawImage(w4, 128, 32, 32, 32);  // [4,1] Gothic recessed blind stone arch

            // [7,1]: Midnight Void
            using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 224, 32, 32, 32);

            // [0..7, 3]: Flush 14px mitered dark stone wall border caps + 4 corner posts
            Color voidCol = Color.FromArgb(255, 11, 17, 30);
            using (var hCap = BuildStoneCapH())
            using (var vCap = BuildStoneCapV())
            using (var dw   = BuildTowerDoorway(hCap, outdoorStone))
            using (var sf   = BuildStoopFade(outdoorStone)) {
                g.DrawImage(dw, 0,  64, 32, 32);  // [0,2] South arched stone doorway threshold
                g.DrawImage(sf, 32, 64, 32, 32);  // [1,2] Wet stone stoop fade

                using (var vb = new SolidBrush(voidCol)) g.FillRectangle(vb, 0, 96, 256, 32);
                g.DrawImage(hCap, 0,       96 + 18, 32, 14); // [0,3] Top beam
                g.DrawImage(hCap, 32,      96,      32, 14); // [1,3] Bottom beam
                g.DrawImage(vCap, 64 + 18, 96,      14, 32); // [2,3] Left beam
                g.DrawImage(vCap, 96,      96,      14, 32); // [3,3] Right beam
                using (var cor = Crop(hCap, 0, 0, 14, 14)) {
                    g.DrawImage(cor, 128 + 18, 96 + 18, 14, 14); // [4,3] NW
                    g.DrawImage(cor, 160,      96 + 18, 14, 14); // [5,3] NE
                    g.DrawImage(cor, 192 + 18, 96,      14, 14); // [6,3] SW
                    g.DrawImage(cor, 224,      96,      14, 14); // [7,3] SE
                }
            }

            tAtlas.Save(Path.Combine(contentDir, "pl-tower-tileset.png"), ImageFormat.Png);
            Console.WriteLine("pl-tower-tileset.png -> 256x160");
        }

        // =====================================================================
        // 2. BUILD pl-river-tileset.png (256x128 = 8x4 of 32x32)
        // =====================================================================
        using (var townAt = new Bitmap(Path.Combine(contentDir, "pl-town-tileset.png")))
        using (var meadowBase = Crop(townAt, 0, 160, 32, 32)) // Exact 457ae50c rain-night meadow grass tile from wild_forest [0,5] or check!
        using (var rAtlas = new Bitmap(256, 128, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(rAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            // Load exact lower meadow grass tile directly from trail_wild_meadow-sheet.png (guaranteed byte-identical 457ae50c!)
            using (var wSheet = new Bitmap(Path.Combine(@"e:\jrpg\art-src\pixellab\ch5-trail", "trail_wild_meadow-sheet.png")))
            using (var exactGrass = Crop(wSheet, 0, 96, 32, 32))
            using (var deckA = BuildBridgeStone(0))
            using (var deckB = BuildBridgeStone(1))
            using (var deckN = BuildBridgeStone(2))
            using (var deckS = BuildBridgeStone(3))
            using (var pierM = BuildBridgeStone(4))
            using (var pierL = BuildBridgeStone(5))
            using (var pierR = BuildBridgeStone(6))
            using (var deckC = BuildBridgeStone(7))
            using (var wat0  = BuildRiverWater(0))
            using (var wat1  = BuildRiverWater(1))
            using (var watN  = BuildRiverWater(2))
            using (var watS  = BuildRiverWater(3)) {
                // Row 0: Bridge Paving & Pier Slabs
                g.DrawImage(deckA,   0, 0, 32, 32); // [0,0]
                g.DrawImage(deckB,  32, 0, 32, 32); // [1,0]
                g.DrawImage(deckN,  64, 0, 32, 32); // [2,0]
                g.DrawImage(deckS,  96, 0, 32, 32); // [3,0]
                g.DrawImage(pierM, 128, 0, 32, 32); // [4,0]
                g.DrawImage(pierL, 160, 0, 32, 32); // [5,0]
                g.DrawImage(pierR, 192, 0, 32, 32); // [6,0]
                g.DrawImage(deckC, 224, 0, 32, 32); // [7,0]

                // Row 1: Vermilion-Mahogany Bridge Railings
                using (var rn0 = BuildBridgeRailing(watS, deckN, true,  false)) g.DrawImage(rn0,  0, 32, 32, 32); // [0,1]
                using (var rn1 = BuildBridgeRailing(watS, deckN, true,  true))  g.DrawImage(rn1, 32, 32, 32, 32); // [1,1]
                using (var rs0 = BuildBridgeRailing(watN, deckS, false, false)) g.DrawImage(rs0, 64, 32, 32, 32); // [2,1]
                using (var rs1 = BuildBridgeRailing(watN, deckS, false, true))  g.DrawImage(rs1, 96, 32, 32, 32); // [3,1]

                // Row 2: Shimmering Mist-River Water
                g.DrawImage(wat0,  0, 64, 32, 32); // [0,2]
                g.DrawImage(wat1, 32, 64, 32, 32); // [1,2]
                g.DrawImage(watN, 64, 64, 32, 32); // [2,2]
                g.DrawImage(watS, 96, 64, 32, 32); // [3,2]

                // Row 3: Mossy Cut-Stone Embankments (North Row 5 & South Row 16)
                using (var en0 = BuildEmbankment(exactGrass, watN, true,  0)) g.DrawImage(en0,  0, 96, 32, 32); // [0,3]
                using (var en1 = BuildEmbankment(exactGrass, watN, true,  1)) g.DrawImage(en1, 32, 96, 32, 32); // [1,3]
                using (var es0 = BuildEmbankment(exactGrass, watS, false, 0)) g.DrawImage(es0, 64, 96, 32, 32); // [2,3]
                using (var es1 = BuildEmbankment(exactGrass, watS, false, 1)) g.DrawImage(es1, 96, 96, 32, 32); // [3,3]
            }

            rAtlas.Save(Path.Combine(contentDir, "pl-river-tileset.png"), ImageFormat.Png);
            Console.WriteLine("pl-river-tileset.png -> 256x128");
        }

        // =====================================================================
        // 3. COMPILE ALL 13 BESPOKE TIGHT-CROPPED PIXELLAB SPRITES!
        // =====================================================================
        SavePairNormalized(
            Path.Combine(towerSrc, "tower-clockwork-stopped.png"),
            Path.Combine(towerSrc, "tower-clockwork-lit.png"),
            Path.Combine(contentDir, "pl-tower-clockwork-stopped.png"),
            Path.Combine(contentDir, "pl-tower-clockwork-lit.png")
        );
        SaveTight(Path.Combine(towerSrc, "tower-rose-window.png"),    Path.Combine(contentDir, "pl-tower-rose-window.png"));
        SaveTight(Path.Combine(towerSrc, "tower-tool-cubby.png"),     Path.Combine(contentDir, "pl-tower-tool-cubby.png"));
        SaveTight(Path.Combine(towerSrc, "tower-service-bench.png"),  Path.Combine(contentDir, "pl-tower-service-bench.png"));
        SaveTight(Path.Combine(towerSrc, "tower-notes-podium.png"),   Path.Combine(contentDir, "pl-tower-notes-podium.png"));
        SaveTight(Path.Combine(towerSrc, "tower-weights-rack.png"),   Path.Combine(contentDir, "pl-tower-weights-rack.png"));
        SaveTight(Path.Combine(towerSrc, "tower-chain-column.png"),   Path.Combine(contentDir, "pl-tower-chain-column.png"));

        SaveTight(Path.Combine(riverSrc, "river-name-stele.png"),       Path.Combine(contentDir, "pl-river-name-stele.png"));
        SaveTight(Path.Combine(riverSrc, "river-bridge-lamp.png"),      Path.Combine(contentDir, "pl-river-bridge-lamp.png"));
        SaveTight(Path.Combine(riverSrc, "river-bridge-post.png"),      Path.Combine(contentDir, "pl-river-post-left.png"),  false);
        SaveTight(Path.Combine(riverSrc, "river-bridge-post.png"),      Path.Combine(contentDir, "pl-river-post-right.png"), true);
        SaveTight(Path.Combine(riverSrc, "river-floating-lantern.png"), Path.Combine(contentDir, "pl-river-floating-lantern.png"));
        SaveTight(Path.Combine(riverSrc, "river-willow.png"),           Path.Combine(contentDir, "pl-river-willow.png"));
        Console.WriteLine("DONE_BUILD_CH5_CH6");
    }
}
