using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabTownRoomsBuilder {
    static int ClampByte(double v) { return v < 0 ? 0 : (v > 255 ? 255 : (int)Math.Round(v)); }

    static Bitmap Crop(Bitmap src, int x, int y, int w, int h) {
        var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(dst)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(src, new Rectangle(0, 0, w, h), new Rectangle(x, y, w, h), GraphicsUnit.Pixel);
        }
        return dst;
    }

    static Bitmap BuildDoorwayTile(Bitmap stoneTile) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                if (y < 16) {
                    if (x < 3 || x >= 29) {
                        // Crisp dark walnut timber jamb matching PixelLab room south wall border
                        int shade = (x == 2 || x == 29) ? 38 : ((x == 1 || x == 30) ? 74 : 52);
                        dst.SetPixel(x, y, Color.FromArgb(255, shade + 10, shade, Math.Max(18, shade - 8)));
                    } else {
                        int grain = ((x * 7 + y * 3) % 5) - 2;
                        Color sill;
                        if (y == 0)       sill = Color.FromArgb(255, 42, 27, 18);
                        else if (y <= 3)  sill = Color.FromArgb(255, ClampByte(142 + grain * 2), ClampByte(100 + grain * 2), ClampByte(64 + grain));
                        else if (y == 4)  sill = Color.FromArgb(255, 50, 32, 20);
                        else if (y == 5)  sill = Color.FromArgb(255, 84, 57, 38);
                        else if (y <= 8)  sill = Color.FromArgb(255, ClampByte(124 + grain * 2), ClampByte(86 + grain * 2), ClampByte(54 + grain));
                        else if (y == 9)  sill = Color.FromArgb(255, 46, 29, 18);
                        else if (y == 10) sill = Color.FromArgb(255, 76, 50, 32);
                        else if (y <= 13) sill = Color.FromArgb(255, ClampByte(102 + grain * 2), ClampByte(70 + grain), ClampByte(45 + grain));
                        else if (y == 14) sill = Color.FromArgb(255, 38, 24, 16);
                        else              sill = Color.FromArgb(255, 22, 18, 22);
                        dst.SetPixel(x, y, sill);
                    }
                } else {
                    var sc = stoneTile.GetPixel(x, y);
                    double dy = (y - 16.0) / 15.0;
                    double dx = Math.Abs(x - 15.5) / 18.0;
                    double spill = Math.Max(0.0, 1.0 - dy * 1.15) * Math.Max(0.0, 1.0 - dx * 0.65);
                    double r = sc.R * (0.94 - dy * 0.14) + spill * 44.0;
                    double gg = sc.G * (0.94 - dy * 0.14) + spill * 28.0;
                    double b = sc.B * (0.95 - dy * 0.10) + spill * 6.0;
                    if (y == 16) { r *= 0.68; gg *= 0.68; b *= 0.72; }
                    double edgeMix = 1.0;
                    if (x == 0 || x == 31) edgeMix = 0.25;
                    else if (x == 1 || x == 30) edgeMix = 0.62;
                    dst.SetPixel(x, y, Color.FromArgb(255,
                        ClampByte(voidCol.R + (r - voidCol.R) * edgeMix),
                        ClampByte(voidCol.G + (gg - voidCol.G) * edgeMix),
                        ClampByte(voidCol.B + (b - voidCol.B) * edgeMix)));
                }
            }
        }
        return dst;
    }

    static Bitmap BuildStoopFadeTile(Bitmap stoneTile) {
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
                    ClampByte(voidCol.R + (sc.R * 0.82 - voidCol.R) * q),
                    ClampByte(voidCol.G + (sc.G * 0.82 - voidCol.G) * q),
                    ClampByte(voidCol.B + (sc.B * 0.88 - voidCol.B) * q)));
            }
        }
        return dst;
    }

    static void PaintCleanJapaneseTatamiFloor(Bitmap atlas, Bitmap litSrc) {
        // Authentic 2:1 Japanese shugijiki tatami layout for 7x6 interior floor (cols 1..7, rows 2..7 => x=32..255, y=64..255).
        // Each mat is 64x32 (horizontal) or 32x64 (vertical) with calm woven igusa straw and crisp 2px dark brocade heri ONLY on its two long edges!
        int[,] mats = new int[,] {
            // { col0, row0, wCols, hRows } relative to floor origin (x=32, y=64)
            {0,0, 2,1}, {2,0, 2,1}, {4,0, 2,1}, {6,0, 1,2},
            {0,1, 1,2}, {1,1, 2,1}, {3,1, 2,1}, {5,1, 1,2},
            {1,2, 2,1}, {3,2, 2,1}, {6,2, 1,2},
            {0,3, 1,2}, {1,3, 2,1}, {3,3, 2,1}, {5,3, 1,2},
            {1,4, 2,1}, {3,4, 2,1}, {6,4, 1,2},
            {0,5, 2,1}, {2,5, 2,1}, {4,5, 2,1}
        };
        int ox = 32, oy = 64;
        for (int m = 0; m < mats.GetLength(0); m++) {
            int mc = mats[m, 0], mr = mats[m, 1], mw = mats[m, 2], mh = mats[m, 3];
            bool horiz = mw > mh;
            int px0 = ox + mc * 32, py0 = oy + mr * 32;
            int pw = mw * 32, ph = mh * 32;
            // Subtle per-mat tonal shift (warm/cool olive variation typical of real woven tatami depending on weave angle)
            int tint = horiz ? 4 : -4;
            for (int ly = 0; ly < ph; ly++) {
                for (int lx = 0; lx < pw; lx++) {
                    int ax = px0 + lx, ay = py0 + ly;
                    Color c;
                    bool onLongEdge = horiz ? (ly == 0 || ly == ph - 1) : (lx == 0 || lx == pw - 1);
                    bool onHeriBand = horiz ? (ly == 1 || ly == ph - 2) : (lx == 1 || lx == pw - 2);
                    bool onShortSeam = horiz ? (lx == 0 || lx == pw - 1) : (ly == 0 || ly == ph - 1);
                    if (onLongEdge) {
                        c = Color.FromArgb(255, 36, 54, 42);
                    } else if (onHeriBand) {
                        int pat = ((lx + ly) & 1) == 0 ? 5 : -3;
                        c = Color.FromArgb(255, ClampByte(52 + pat), ClampByte(76 + pat), ClampByte(58 + pat));
                    } else if (onShortSeam) {
                        c = Color.FromArgb(255, 86, 102, 72);
                    } else {
                        // Fine crisp igusa reed weave running perpendicular to the mat's long axis
                        int rib = horiz ? (lx & 1) : (ly & 1);
                        int cross = horiz ? ((ly + (lx / 6)) % 4 == 0 ? -4 : 0) : ((lx + (ly / 6)) % 4 == 0 ? -4 : 0);
                        int micro = (((ax * 13 + ay * 7) % 5) - 2);
                        int d = (rib == 0 ? 3 : -3) + cross + micro + tint;
                        c = Color.FromArgb(255, ClampByte(124 + d), ClampByte(138 + d), ClampByte(96 + d));
                    }
                    // Preserve subtle warm amber lantern glow wash in bottom-right corner from PixelLab lit.png
                    double distLantern = Math.Sqrt(Math.Pow(ax - 242.0, 2) + Math.Pow(ay - 236.0, 2));
                    if (distLantern < 86.0) {
                        double glow = Math.Pow(1.0 - distLantern / 86.0, 1.8) * 0.42;
                        c = Color.FromArgb(255,
                            ClampByte(c.R + 76 * glow),
                            ClampByte(c.G + 44 * glow),
                            ClampByte(c.B - 10 * glow));
                    }
                    // Subtle top-wall ambient occlusion shadow along row 2 top 3px
                    if (ay < oy + 3) {
                        double ao = 0.72 + (ay - oy) * 0.09;
                        c = Color.FromArgb(255, ClampByte(c.R * ao), ClampByte(c.G * ao), ClampByte(c.B * ao));
                    }
                    atlas.SetPixel(ax, ay, c);
                }
            }
        }
    }

    public static void BuildRoom(string roomDir, string contentDir, string atlasName, string spritePrefix,
        int[][] shadows, int spriteCount, Bitmap stoneTile, bool cleanTatami) {
        using (var lit = new Bitmap(Path.Combine(roomDir, "lit.png")))
        using (var atlas = new Bitmap(288, 320, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(atlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 0, 0, 288, 320);

            // Stamp PixelLab 256x256 furniture-free lit room at exact (+16, +16) so 7x6 floor aligns to integer cols 1..7, rows 2..7!
            g.DrawImage(lit, 16, 16, 256, 256);

            // Optional: replace noisy irregular tatami lines with serene authentic 2:1 Japanese shugijiki tatami!
            if (cleanTatami) PaintCleanJapaneseTatamiFloor(atlas, lit);

            // Apply PixelLab shadow.f density masks (R=0 transparent/no shadow, R>0 shadow darkening!)
            for (int i = 0; i < shadows.Length; i++) {
                int idx = shadows[i][0], sx = shadows[i][1], sy = shadows[i][2];
                string sp = Path.Combine(roomDir, "shadow_" + idx + ".png");
                if (File.Exists(sp)) {
                    using (var sh = new Bitmap(sp)) {
                        for (int y = 0; y < sh.Height; y++) {
                            int dy = sy + 16 + y;
                            if (dy < 0 || dy >= 320) continue;
                            for (int x = 0; x < sh.Width; x++) {
                                int dx = sx + 16 + x;
                                if (dx < 0 || dx >= 288) continue;
                                double f = sh.GetPixel(x, y).R / 255.0;
                                if (f > 0.03) {
                                    var bg = atlas.GetPixel(dx, dy);
                                    double mult = 1.0 - f * 0.42;
                                    atlas.SetPixel(dx, dy, Color.FromArgb(255,
                                        ClampByte(bg.R * mult),
                                        ClampByte(bg.G * mult),
                                        ClampByte(bg.B * mult)));
                                }
                            }
                        }
                    }
                }
            }

            // Stamp seamless grooved walnut threshold sill + warm-lit outdoor cobblestone stoop at [4, 8] & fade at [4, 9]!
            using (var doorTile = BuildDoorwayTile(stoneTile))
            using (var fadeTile = BuildStoopFadeTile(stoneTile)) {
                g.DrawImage(doorTile, 4 * 32, 8 * 32, 32, 32);
                g.DrawImage(fadeTile, 4 * 32, 9 * 32, 32, 32);
            }

            atlas.Save(Path.Combine(contentDir, atlasName + ".png"), ImageFormat.Png);
        }

        // Copy all 1:1 native cut-out furniture sprites directly into godot/content/
        for (int i = 0; i < spriteCount; i++) {
            string src = Path.Combine(roomDir, "sprite_" + i + ".png");
            string dst = Path.Combine(contentDir, spritePrefix + i + ".png");
            File.Copy(src, dst, true);
        }
    }

    public static void BuildAll(string contentDir, int cobbleX, int cobbleY,
        int[][] eastShadows, int eastCount,
        int[][] swShadows, int swCount,
        int[][] seShadows, int seCount) {
        string roomsRoot = @"e:\jrpg\art-src\pixellab\ch2\rooms";
        using (var cbSheet = new Bitmap(@"e:\jrpg\art-src\pixellab\ch2\town_cobble-sheet.png"))
        using (var stoneTile = Crop(cbSheet, cobbleX, cobbleY, 32, 32)) {
            BuildRoom(Path.Combine(roomsRoot, "town-east-home"), contentDir, "pl-room-east-tileset", "pl-re-", eastShadows, eastCount, stoneTile, true);
            BuildRoom(Path.Combine(roomsRoot, "town-sw-home"),   contentDir, "pl-room-sw-tileset",   "pl-rsw-", swShadows,  swCount,   stoneTile, false);
            BuildRoom(Path.Combine(roomsRoot, "town-se-shop"),   contentDir, "pl-room-se-tileset",   "pl-rse-", seShadows,  seCount,   stoneTile, false);
        }
    }
}
