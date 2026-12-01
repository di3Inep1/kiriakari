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

    public static void BuildRoom(string roomDir, string contentDir, string atlasName, string spritePrefix,
        int[][] shadows, int spriteCount, Bitmap stoneTile) {
        using (var lit = new Bitmap(Path.Combine(roomDir, "lit.png")))
        using (var atlas = new Bitmap(288, 320, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(atlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 0, 0, 288, 320);

            // Stamp PixelLab 256x256 furniture-free lit room at exact (+16, +16) so 7x6 floor aligns to integer cols 1..7, rows 2..7!
            g.DrawImage(lit, 16, 16, 256, 256);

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
            BuildRoom(Path.Combine(roomsRoot, "town-east-home"), contentDir, "pl-room-east-tileset", "pl-re-", eastShadows, eastCount, stoneTile);
            BuildRoom(Path.Combine(roomsRoot, "town-sw-home"),   contentDir, "pl-room-sw-tileset",   "pl-rsw-", swShadows,  swCount,   stoneTile);
            BuildRoom(Path.Combine(roomsRoot, "town-se-shop"),   contentDir, "pl-room-se-tileset",   "pl-rse-", seShadows,  seCount,   stoneTile);
        }
    }
}
