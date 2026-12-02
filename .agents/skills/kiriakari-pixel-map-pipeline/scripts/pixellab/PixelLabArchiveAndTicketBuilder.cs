using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabArchiveAndTicketBuilder {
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

    static Bitmap BuildDoorwayTile(Bitmap hCap, Bitmap stoneTile) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                if (y < 14) {
                    if (x < 4 || x >= 28) {
                        var c = hCap.GetPixel(Math.Min(x, hCap.Width - 1), Math.Min(y, hCap.Height - 1));
                        if (x == 3 || x == 28)
                            dst.SetPixel(x, y, Color.FromArgb(255, ClampByte(c.R * 0.42), ClampByte(c.G * 0.40), ClampByte(c.B * 0.38)));
                        else if (x == 2 || x == 29)
                            dst.SetPixel(x, y, Color.FromArgb(255, ClampByte(c.R * 1.12), ClampByte(c.G * 1.06), ClampByte(c.B * 0.98)));
                        else
                            dst.SetPixel(x, y, c);
                    } else {
                        int grain = ((x * 7 + y * 3) % 5) - 2;
                        Color sill;
                        if (y == 0)       sill = Color.FromArgb(255, 40, 24, 18);
                        else if (y <= 2)  sill = Color.FromArgb(255, ClampByte(138 + grain * 2), ClampByte(92 + grain * 2), ClampByte(58 + grain));
                        else if (y == 3)  sill = Color.FromArgb(255, 48, 30, 20);
                        else if (y == 4)  sill = Color.FromArgb(255, 80, 52, 34);
                        else if (y <= 7)  sill = Color.FromArgb(255, ClampByte(120 + grain * 2), ClampByte(80 + grain * 2), ClampByte(50 + grain));
                        else if (y == 8)  sill = Color.FromArgb(255, 44, 28, 18);
                        else if (y == 9)  sill = Color.FromArgb(255, 74, 48, 32);
                        else if (y <= 11) sill = Color.FromArgb(255, ClampByte(100 + grain * 2), ClampByte(66 + grain), ClampByte(42 + grain));
                        else if (y == 12) sill = Color.FromArgb(255, 36, 22, 16);
                        else              sill = Color.FromArgb(255, 22, 18, 22);
                        dst.SetPixel(x, y, sill);
                    }
                } else {
                    var sc = stoneTile.GetPixel(x, y);
                    double dy = (y - 14.0) / 17.0;
                    double dx = Math.Abs(x - 15.5) / 18.0;
                    double spill = Math.Max(0.0, 1.0 - dy * 1.15) * Math.Max(0.0, 1.0 - dx * 0.65);
                    double r = sc.R * (0.94 - dy * 0.14) + spill * 46.0;
                    double gg = sc.G * (0.94 - dy * 0.14) + spill * 30.0;
                    double b = sc.B * (0.95 - dy * 0.10) + spill * 6.0;
                    if (y == 14) { r *= 0.68; gg *= 0.68; b *= 0.72; }
                    double edgeMix = (x == 0 || x == 31) ? 0.25 : ((x == 1 || x == 30) ? 0.62 : 1.0);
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

    static Bitmap BuildRunnerCarpetTile(Bitmap floorBase, bool isLeft, bool topCap, bool botCap) {
        var dst = new Bitmap(floorBase);
        int x0 = isLeft ? 4 : 0;
        int x1 = isLeft ? 31 : 27;
        int y0 = topCap ? 5 : 0;
        int y1 = botCap ? 26 : 31;
        for (int y = y0; y <= y1; y++) {
            for (int x = x0; x <= x1; x++) {
                bool outerX = (isLeft && x == x0) || (!isLeft && x == x1);
                bool outerY = (topCap && y == y0) || (botCap && y == y1);
                bool goldX  = (isLeft && (x == x0 + 2 || x == x0 + 3)) || (!isLeft && (x == x1 - 2 || x == x1 - 3));
                bool goldY  = (topCap && (y == y0 + 2 || y == y0 + 3)) || (botCap && (y == y1 - 2 || y == y1 - 3));
                int weave = (((x + y) & 1) == 0 ? 4 : -4) + (((x * 5 + y * 3) % 5) - 2);
                Color c;
                if (outerX || outerY) {
                    c = Color.FromArgb(255, 42, 18, 22);
                } else if (goldX || goldY) {
                    c = Color.FromArgb(255, ClampByte(178 + weave), ClampByte(138 + weave), ClampByte(74 + weave));
                } else {
                    // Rich muted school-archive burgundy runner with subtle diamond brocade
                    bool motif = ((x + y) % 8 == 0) || ((x - y + 64) % 8 == 0);
                    int m = motif ? 10 : 0;
                    c = Color.FromArgb(255, ClampByte(98 + weave + m), ClampByte(34 + weave / 2 + m / 2), ClampByte(38 + weave / 2 + m / 2));
                }
                dst.SetPixel(x, y, c);
            }
        }
        // Subtle gold tassels on topCap / botCap
        if (topCap || botCap) {
            int fy = topCap ? y0 - 2 : y1 + 1;
            for (int x = x0 + 1; x <= x1 - 1; x += 2) {
                for (int dy = 0; dy < 2; dy++) {
                    int py = fy + dy;
                    if (py >= 0 && py < 32)
                        dst.SetPixel(x, py, Color.FromArgb(255, 168, 132, 76));
                }
            }
        }
        return dst;
    }

    static Bitmap BuildEastDoorTile(bool upper) {
        var dst = new Bitmap(32, 32, PixelFormat.Format32bppArgb);
        Color voidCol = Color.FromArgb(255, 11, 17, 30);
        for (int y = 0; y < 32; y++) {
            for (int x = 0; x < 32; x++) {
                if (x >= 14) {
                    dst.SetPixel(x, y, voidCol);
                } else if (x < 3) {
                    // Mahogany inner door frame jamb flush with 14px right border beam!
                    int shade = (x == 0) ? 34 : ((x == 1) ? 76 : 42);
                    dst.SetPixel(x, y, Color.FromArgb(255, shade + 16, shade, Math.Max(14, shade - 10)));
                } else if (upper && y < 5) {
                    // Upper lintel molding
                    int shade = (y == 0 || y == 4) ? 32 : 76;
                    dst.SetPixel(x, y, Color.FromArgb(255, shade + 18, shade, Math.Max(14, shade - 10)));
                } else {
                    // Recessed dark wooden side passage door panels leading out to clocktower trail
                    int grain = ((x * 5 + y * 3) % 5) - 2;
                    bool panelEdge = (x == 3 || x == 13 || (!upper && y == 31));
                    bool brassKnob = (!upper && x >= 6 && x <= 8 && y >= 10 && y <= 12);
                    if (brassKnob)
                        dst.SetPixel(x, y, Color.FromArgb(255, 214, 170, 88));
                    else if (panelEdge)
                        dst.SetPixel(x, y, Color.FromArgb(255, 28, 18, 16));
                    else if (upper && y >= 9 && y <= 24 && x >= 5 && x <= 11)
                        // Frosted rainy transom window pane glowing cool indigo-blue from the forest trail!
                        dst.SetPixel(x, y, Color.FromArgb(255, ClampByte(34 + grain * 2), ClampByte(52 + grain * 2), ClampByte(80 + grain * 2)));
                    else
                        dst.SetPixel(x, y, Color.FromArgb(255, ClampByte(74 + grain * 2), ClampByte(48 + grain), ClampByte(34 + grain)));
                }
            }
        }
        return dst;
    }

    public static void BuildAll(string srcDir, string contentDir) {
        // =========================================================================
        // 1. UPDATE item-icons-48.png SLOT 8 WITH 0716 TICKET ICON + DESK SPRITE!
        // =========================================================================
        string origIcons = Path.Combine(srcDir, "orig-item-icons-48.png");
        string curIcons  = Path.Combine(contentDir, "item-icons-48.png");
        if (!File.Exists(origIcons)) File.Copy(curIcons, origIcons);
        using (var oldIcons = new Bitmap(origIcons))
        using (var tkRaw = new Bitmap(Path.Combine(srcDir, "ticket-0716-icon.png")))
        using (var tkTight = TightCrop(tkRaw))
        using (var newIcons = new Bitmap(oldIcons.Width, oldIcons.Height, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(newIcons)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(oldIcons, 0, 0, oldIcons.Width, oldIcons.Height);
            // Clear slot 8 (col 0, row 2 -> x=0, y=96, 48x48) and draw vintage 0716 ticket centered!
            g.CompositingMode = CompositingMode.SourceCopy;
            using (var clr = new SolidBrush(Color.Transparent)) g.FillRectangle(clr, 0, 96, 48, 48);
            g.CompositingMode = CompositingMode.SourceOver;
            g.DrawImage(tkTight, (48 - tkTight.Width) / 2, 96 + (48 - tkTight.Height) / 2, tkTight.Width, tkTight.Height);
            newIcons.Save(curIcons, ImageFormat.Png);
            Console.WriteLine("item-icons-48.png updated slot 8 with 0716 ticket (" + tkTight.Width + "x" + tkTight.Height + ")");

            // Crisp miniature ticket resting on the station-office ticket counter (14x10)
            using (var mini = new Bitmap(14, 10, PixelFormat.Format32bppArgb))
            using (var mg = Graphics.FromImage(mini)) {
                mg.InterpolationMode = InterpolationMode.NearestNeighbor;
                mg.PixelOffsetMode = PixelOffsetMode.Half;
                mg.DrawImage(tkTight, new Rectangle(0, 0, 14, 10), new Rectangle(0, 0, tkTight.Width, tkTight.Height), GraphicsUnit.Pixel);
                mini.Save(Path.Combine(contentDir, "pl-office-ticket.png"), ImageFormat.Png);
                Console.WriteLine("pl-office-ticket.png -> 14x10");
            }
        }

        // =========================================================================
        // 2. BUILD pl-archive-tileset.png (256x128 = 8x4 of native 32x32 tiles!)
        //    Crop full seamless 32x32 floor/wall/beam tiles from pl-office-tileset.png!
        // =========================================================================
        using (var offAt    = new Bitmap(Path.Combine(contentDir, "pl-office-tileset.png")))
        using (var offFl0   = Crop(offAt, 0,   0,  32, 32))
        using (var offFl1   = Crop(offAt, 32,  0,  32, 32))
        using (var offWallT = Crop(offAt, 0,   32, 32, 32))
        using (var offWallB = Crop(offAt, 0,   64, 32, 32))
        using (var hCap     = Crop(offAt, 0,   114, 32, 14))
        using (var vCap     = Crop(offAt, 82,  96,  14, 32))
        using (var archWin  = new Bitmap(Path.Combine(srcDir, "arch-window.png")))
        using (var townAt   = new Bitmap(Path.Combine(contentDir, "pl-town-tileset.png")))
        using (var stone    = Crop(townAt, 0, 96, 32, 32))
        using (var atlas    = new Bitmap(256, 128, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(atlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            // [0,0] & [1,0]: Rich polished dark-mahogany school library hardwood floor planks (IDENTICAL brightness = zero checkerboard!)
            using (var fl0 = new Bitmap(32, 32, PixelFormat.Format32bppArgb))
            using (var fl1 = new Bitmap(32, 32, PixelFormat.Format32bppArgb)) {
                for (int y = 0; y < 32; y++)
                    for (int x = 0; x < 32; x++) {
                        var c0 = offFl0.GetPixel(x, y);
                        var c1 = offFl1.GetPixel(x, y);
                        fl0.SetPixel(x, y, Color.FromArgb(255, ClampByte(c0.R * 0.80 + 6), ClampByte(c0.G * 0.72 + 2), ClampByte(c0.B * 0.68 + 3)));
                        fl1.SetPixel(x, y, Color.FromArgb(255, ClampByte(c1.R * 0.80 + 6), ClampByte(c1.G * 0.72 + 2), ClampByte(c1.B * 0.68 + 3)));
                    }
                g.DrawImage(fl0, 0, 0, 32, 32);
                g.DrawImage(fl1, 32, 0, 32, 32);

                // [2,0]..[7,0]: Deep burgundy & antique-gold reading aisle runner carpet tiles!
                using (var cL  = BuildRunnerCarpetTile(fl0, true,  false, false)) g.DrawImage(cL,  64, 0, 32, 32);
                using (var cR  = BuildRunnerCarpetTile(fl0, false, false, false)) g.DrawImage(cR,  96, 0, 32, 32);
                using (var cTL = BuildRunnerCarpetTile(fl0, true,  true,  false)) g.DrawImage(cTL, 128, 0, 32, 32);
                using (var cTR = BuildRunnerCarpetTile(fl0, false, true,  false)) g.DrawImage(cTR, 160, 0, 32, 32);
                using (var cBL = BuildRunnerCarpetTile(fl0, true,  false, true))  g.DrawImage(cBL, 192, 0, 32, 32);
                using (var cBR = BuildRunnerCarpetTile(fl0, false, false, true))  g.DrawImage(cBR, 224, 0, 32, 32);
            }

            // [0,1..2] & [1,1..2]: Mahogany vertical schoolhouse north wall wainscoting
            using (var wTop = new Bitmap(32, 32, PixelFormat.Format32bppArgb))
            using (var wBot = new Bitmap(32, 32, PixelFormat.Format32bppArgb)) {
                for (int y = 0; y < 32; y++)
                    for (int x = 0; x < 32; x++) {
                        var ct = offWallT.GetPixel(x, y);
                        var cb = offWallB.GetPixel(x, y);
                        wTop.SetPixel(x, y, Color.FromArgb(255, ClampByte(ct.R * 0.82 + 6), ClampByte(ct.G * 0.72 + 1), ClampByte(ct.B * 0.68 + 2)));
                        // Lower wall: subtle carved dado rail at y=0..2 preserving crisp dark baseboard at bottom
                        if (y == 0 || y == 2)
                            wBot.SetPixel(x, y, Color.FromArgb(255, 34, 21, 18));
                        else if (y == 1)
                            wBot.SetPixel(x, y, Color.FromArgb(255, ClampByte(cb.R * 1.06 + 12), ClampByte(cb.G * 0.92 + 4), ClampByte(cb.B * 0.82 + 2)));
                        else
                            wBot.SetPixel(x, y, Color.FromArgb(255, ClampByte(cb.R * 0.82 + 6), ClampByte(cb.G * 0.72 + 1), ClampByte(cb.B * 0.68 + 2)));
                    }
                g.DrawImage(wTop, 0, 32, 32, 32);
                g.DrawImage(wBot, 0, 64, 32, 32);
                g.DrawImage(wTop, 32, 32, 32, 32);
                g.DrawImage(wBot, 32, 64, 32, 32);

                // [2..3, 1..2]: 64x64 Arched Rain-Streaked Schoolhouse Window set cleanly into mahogany north wall!
                g.DrawImage(wTop, 64, 32, 32, 32);
                g.DrawImage(wTop, 96, 32, 32, 32);
                g.DrawImage(wBot, 64, 64, 32, 32);
                g.DrawImage(wBot, 96, 64, 32, 32);
                g.DrawImage(archWin, 64, 32, 64, 64);

                // [6, 1..2]: East-wall side wooden doorway to Clocktower Trail!
                using (var edU = BuildEastDoorTile(true))  g.DrawImage(edU, 192, 32, 32, 32);
                using (var edL = BuildEastDoorTile(false)) g.DrawImage(edL, 192, 64, 32, 32);
            }

            // [7, 2]: Midnight void (#0b111e)
            using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 224, 64, 32, 32);

            // [0..7, 3]: Exact flush 14px mitered mahogany library border beams & 4 corner posts!
            Color voidCol = Color.FromArgb(255, 11, 17, 30);
            Action<Bitmap> tintMahogany = (b) => {
                for (int y = 0; y < b.Height; y++)
                    for (int x = 0; x < b.Width; x++) {
                        var c = b.GetPixel(x, y);
                        b.SetPixel(x, y, Color.FromArgb(255, ClampByte(c.R * 0.78 + 7), ClampByte(c.G * 0.68 + 2), ClampByte(c.B * 0.64 + 2)));
                    }
            };
            tintMahogany(hCap); tintMahogany(vCap);

            // [4,2] South doorway grooved wooden threshold & [5,2] Bayer-dithered wet stone stoop fade!
            using (var dw = BuildDoorwayTile(hCap, stone)) g.DrawImage(dw, 128, 64, 32, 32);
            using (var sf = BuildStoopFadeTile(stone))     g.DrawImage(sf, 160, 64, 32, 32);

            using (var vb = new SolidBrush(voidCol)) g.FillRectangle(vb, 0, 96, 256, 32);
            g.DrawImage(hCap, 0,   96 + 18, 32, 14); // [0,3] Top horizontal wall cap (bottom 14px)
            g.DrawImage(hCap, 32,  96,      32, 14); // [1,3] Bottom horizontal wall cap (top 14px)
            g.DrawImage(vCap, 64 + 18, 96,  14, 32); // [2,3] Left vertical wall cap (right 14px)
            g.DrawImage(vCap, 96,      96,  14, 32); // [3,3] Right vertical wall cap (left 14px)
            // [4,3]..[7,3]: 4 Mitered corner posts (14x14)
            using (var cor = Crop(hCap, 0, 0, 14, 14)) {
                g.DrawImage(cor, 128 + 18, 96 + 18, 14, 14); // [4,3] NW corner
                g.DrawImage(cor, 160,      96 + 18, 14, 14); // [5,3] NE corner
                g.DrawImage(cor, 192 + 18, 96,      14, 14); // [6,3] SW corner
                g.DrawImage(cor, 224,      96,      14, 14); // [7,3] SE corner
            }

            atlas.Save(Path.Combine(contentDir, "pl-archive-tileset.png"), ImageFormat.Png);
            Console.WriteLine("pl-archive-tileset.png -> 256x128");
        }

        // =========================================================================
        // 3. COMPILE ALL 13 TIGHT-CROPPED 1:1 ARCHIVE SPRITES INTO godot/content/!
        // =========================================================================
        SaveTight(Path.Combine(srcDir, "arch-bookshelf.png"),      Path.Combine(contentDir, "pl-arch-bookshelf.png"));
        SaveTight(Path.Combine(srcDir, "arch-front-desk.png"),     Path.Combine(contentDir, "pl-arch-front-desk.png"));
        SavePairNormalized(
            Path.Combine(srcDir, "arch-cabinet-locked.png"),
            Path.Combine(srcDir, "arch-cabinet-open.png"),
            Path.Combine(contentDir, "pl-arch-cabinet-locked.png"),
            Path.Combine(contentDir, "pl-arch-cabinet-open.png")
        );
        SaveTight(Path.Combine(srcDir, "arch-reading-table.png"),  Path.Combine(contentDir, "pl-arch-reading-table.png"));
        SaveTight(Path.Combine(srcDir, "arch-ledger-desk.png"),    Path.Combine(contentDir, "pl-arch-ledger-desk.png"));
        SaveTight(Path.Combine(srcDir, "arch-recorder-desk.png"),  Path.Combine(contentDir, "pl-arch-recorder-desk.png"));
        SaveTight(Path.Combine(srcDir, "arch-filing-cabinet.png"), Path.Combine(contentDir, "pl-arch-filing-cabinet.png"));
        SaveTight(Path.Combine(srcDir, "arch-bulletin.png"),       Path.Combine(contentDir, "pl-arch-bulletin.png"));
        SaveTight(Path.Combine(srcDir, "arch-trolley.png"),        Path.Combine(contentDir, "pl-arch-trolley.png"));
        SaveTight(Path.Combine(srcDir, "arch-ladder.png"),         Path.Combine(contentDir, "pl-arch-ladder.png"));
        SaveTight(Path.Combine(srcDir, "arch-chair.png"),          Path.Combine(contentDir, "pl-arch-chair.png"));
        SaveTight(Path.Combine(srcDir, "arch-clock.png"),          Path.Combine(contentDir, "pl-arch-clock.png"));
    }
}
