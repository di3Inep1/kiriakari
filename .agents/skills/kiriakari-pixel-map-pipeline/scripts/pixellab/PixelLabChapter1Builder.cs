using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class PixelLabChapter1Builder {

    struct DrawCmd {
        public double Depth;
        public Action Draw;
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

    // Touch up crisp pixel Kanji on wooden/cream signboards using KiriakariUI.ttf with SingleBitPerPixelGridFit (zero blur!)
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

    public static void BuildChapter1(string contentDir, string scratchDir,
        int[][] wangStoneMap, int[][] wangBallastMap, int[][] wangForestMap)
    {
        string offSrc = @"e:\jrpg\art-src\pixellab\station-office";
        string bkDir  = @"e:\jrpg\art-src\pixellab\preview-wave1\bk-extracted";
        string extSrc = @"e:\jrpg\art-src\pixellab\station-exterior";
        string extSt  = @"e:\jrpg\art-src\pixellab\station-exterior\structural-tiles";

        // =========================================================================
        // PART 1: BUILD pl-office-tileset.png (256x128 = 8x4 of native 32x32 PixelLab tiles!)
        // =========================================================================
        using (var bkFloor0 = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_0.png")))
        using (var bkFloor1 = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_44.png")))
        using (var bkWallN  = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_1.png")))
        using (var bkWallW  = new Bitmap(Path.Combine(bkDir, "warm_dark_walnut_vertical_wooden_wall_paneling_wit_4.png")))
        using (var win1     = new Bitmap(Path.Combine(offSrc, "window1.png")))
        using (var win2     = new Bitmap(Path.Combine(offSrc, "window2.png")))
        using (var gsSheet  = new Bitmap(Path.Combine(extSrc, "grass_stone-sheet.png")))
        using (var offAtlas = new Bitmap(256, 128, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(offAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;

            // Tight crop #0 & #44 floor tiles (32x28 -> tile cleanly across 32x32) and #1 north wall (32x62 -> 32x64)
            using (var f0 = TightCrop(bkFloor0))
            using (var f1 = TightCrop(bkFloor1))
            using (var wn = TightCrop(bkWallN))
            using (var ww = TightCrop(bkWallW)) {
                // [0,0] & [1,0]: 32x32 native walnut floor planks (1:1 pixel rows stacked cleanly without stretching!)
                g.DrawImage(f0, new Rectangle(0, 0, 32, f0.Height), new Rectangle(0, 0, Math.Min(32, f0.Width), f0.Height), GraphicsUnit.Pixel);
                if (f0.Height < 32) g.DrawImage(f0, new Rectangle(0, f0.Height, 32, 32 - f0.Height), new Rectangle(0, 2, Math.Min(32, f0.Width), 32 - f0.Height), GraphicsUnit.Pixel);

                g.DrawImage(f1, new Rectangle(32, 0, 32, f1.Height), new Rectangle(0, 0, Math.Min(32, f1.Width), f1.Height), GraphicsUnit.Pixel);
                if (f1.Height < 32) g.DrawImage(f1, new Rectangle(32, f1.Height, 32, 32 - f1.Height), new Rectangle(0, 2, Math.Min(32, f1.Width), 32 - f1.Height), GraphicsUnit.Pixel);

                // [0, 1..2]: 32x64 native vertical walnut north wall paneling (1:1 pixels!)
                g.DrawImage(wn, new Rectangle(0, 32, 32, Math.Min(64, wn.Height)), new Rectangle(0, 0, Math.Min(32, wn.Width), Math.Min(64, wn.Height)), GraphicsUnit.Pixel);
                if (wn.Height < 64) g.DrawImage(wn, new Rectangle(0, 32 + wn.Height, 32, 64 - wn.Height), new Rectangle(0, wn.Height - (64 - wn.Height), Math.Min(32, wn.Width), 64 - wn.Height), GraphicsUnit.Pixel);

                // [2..3, 0..1]: 64x64 native window1; [4..5, 0..1]: 64x64 native window2
                g.DrawImage(win1, 64, 0, 64, 64);
                g.DrawImage(win2, 128, 0, 64, 64);

                // [2, 2]: Midnight exterior void (#0b111e)
                using (var vb = new SolidBrush(Color.FromArgb(255, 11, 17, 30))) g.FillRectangle(vb, 64, 64, 32, 32);

                // [3, 2]: Outdoor wet indigo-slate flagstone tile (all-upper tile from grass_stone Wang sheet!)
                for (int i = 0; i < wangStoneMap.Length; i++) {
                    if (wangStoneMap[i][0] == 15) { // NW=1,NE=1,SW=1,SE=1 -> all upper stone!
                        g.DrawImage(gsSheet, new Rectangle(96, 64, 32, 32), new Rectangle(wangStoneMap[i][1], wangStoneMap[i][2], 32, 32), GraphicsUnit.Pixel);
                        break;
                    }
                }

                // Build crisp 32x32 half-tile room border wall caps & 4 corners at row 3 ([0..7, 3]) from wn crown & ww beam!
                // Top horizontal beam ([0, 3], occupies bottom 14px of row 0), Bottom horizontal beam ([1, 3], occupies top 14px of row 9)
                // Left vertical beam ([2, 3], right 14px of col 0), Right vertical beam ([3, 3], left 14px of col 13)
                // Corners NW ([4, 3]), NE ([5, 3]), SW ([6, 3]), SE ([7, 3])
                using (var hCap = Crop(wn, 0, 0, Math.Min(32, wn.Width), 14))
                using (var vCap = Crop(ww, 0, 12, Math.Min(14, ww.Width), 32)) {
                    // [0, 3] Top wall cap (y=18..31)
                    g.DrawImage(hCap, 0, 96 + 18, 32, 14);
                    // [1, 3] South wall cap (y=0..13)
                    g.DrawImage(hCap, 32, 96, 32, 14);
                    // [2, 3] Left wall cap (x=18..31)
                    g.DrawImage(vCap, 64 + 18, 96, 14, 32);
                    // [3, 3] Right wall cap (x=0..13)
                    g.DrawImage(vCap, 96, 96, 14, 32);
                    // 4 crisp corner post blocks (16x16 timber post from hCap/vCap)
                    g.DrawImage(hCap, new Rectangle(128 + 16, 96 + 16, 16, 16), new Rectangle(0, 0, 16, 14), GraphicsUnit.Pixel); // NW
                    g.DrawImage(hCap, new Rectangle(160, 96 + 16, 16, 16), new Rectangle(0, 0, 16, 14), GraphicsUnit.Pixel);      // NE
                    g.DrawImage(hCap, new Rectangle(192 + 16, 96, 16, 16), new Rectangle(0, 0, 16, 14), GraphicsUnit.Pixel);      // SW
                    g.DrawImage(hCap, new Rectangle(224, 96, 16, 16), new Rectangle(0, 0, 16, 14), GraphicsUnit.Pixel);           // SE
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
        using (var rs = SaveTight(Path.Combine(offSrc, "route-map-kiriakari.png"), Path.Combine(contentDir, "pl-office-route-sign.png"))) {
            // Ensure razor-crisp Japanese Kanji 霧灯線 on the cream interior of the route board!
            PaintCrispPixelKanji(rs, new Rectangle(6, 10, rs.Width - 12, 14), Color.FromArgb(255, 232, 220, 196), Color.FromArgb(255, 34, 24, 20), "霧灯線", 11f);
            rs.Save(Path.Combine(contentDir, "pl-office-route-sign.png"), ImageFormat.Png);
        }
        SaveTight(Path.Combine(offSrc, "office_east_bench.png"), Path.Combine(contentDir, "pl-office-east-bench.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "duty-desk.png"), Path.Combine(contentDir, "pl-office-duty-desk.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "reception-counter.png"), Path.Combine(contentDir, "pl-office-counter.png")).Dispose();
        SaveTight(Path.Combine(offSrc, "shoji-screen.png"), Path.Combine(contentDir, "pl-office-screen.png")).Dispose();
        using (var sb = SaveTight(Path.Combine(offSrc, "south-bench.png"), Path.Combine(contentDir, "pl-office-south-bench.png")))
        using (var sbFix = new Bitmap(sb)) {
            // Strip the stray near-white floor strip PixelLab baked under the bench legs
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
        // PART 3: BUILD pl-station-tileset.png (256x256 = 8x8 of native 32x32 PixelLab tiles!)
        //   [0..3, 0..3]: grass_stone-sheet.png (16 Wang tiles)
        //   [4..7, 0..3]: grass_ballast-sheet.png (16 Wang tiles)
        //   [0..3, 4..7]: grass_forest-sheet.png (16 Wang tiles)
        //   [4..7, 4..7]: 16 ext-structural 32x32 tiles!
        // =========================================================================
        using (var gs = new Bitmap(Path.Combine(extSrc, "grass_stone-sheet.png")))
        using (var gb = new Bitmap(Path.Combine(extSrc, "grass_ballast-sheet.png")))
        using (var gf = new Bitmap(Path.Combine(extSrc, "grass_forest-sheet.png")))
        using (var stAtlas = new Bitmap(256, 256, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(stAtlas)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.DrawImage(gs, 0, 0, 128, 128);
            g.DrawImage(gb, 128, 0, 128, 128);
            g.DrawImage(gf, 0, 128, 128, 128);

            var stFiles = Directory.GetFiles(extSt, "*.png");
            Array.Sort(stFiles, StringComparer.Ordinal);
            // Parse trailing _N index so tile index N maps deterministically to (4 + N%4, 4 + N/4)!
            foreach (var sf in stFiles) {
                string bn = Path.GetFileNameWithoutExtension(sf);
                int us = bn.LastIndexOf('_');
                int idx = int.Parse(bn.Substring(us + 1));
                if (idx >= 0 && idx < 16) {
                    using (var tb = new Bitmap(sf)) {
                        g.DrawImage(tb, 128 + (idx % 4) * 32, 128 + (idx / 4) * 32, 32, 32);
                    }
                }
            }
            stAtlas.Save(Path.Combine(contentDir, "pl-station-tileset.png"), ImageFormat.Png);
        }

        // =========================================================================
        // PART 4: SAVE ALL 1:1 NATIVE PIXELLAB STATION EXTERIOR BUILDINGS & PROPS!
        // =========================================================================
        // Align station-house-ortho.png so open doorway centers dead-on X=208 ([6, 7]) when house sits at X=64!
        using (var shRaw = new Bitmap(Path.Combine(extSrc, "station-house-ortho.png")))
        using (var shTc = TightCrop(shRaw))
        using (var shOut = new Bitmap(256, shTc.Height, PixelFormat.Format32bppArgb))
        using (var sg = Graphics.FromImage(shOut)) {
            sg.InterpolationMode = InterpolationMode.NearestNeighbor;
            // Shift house body +12px right inside 256px and fill left 12px seamlessly from leftmost timber/roof bay so doorway lands at x=144 (64+144=208=[6,7])!
            sg.DrawImage(shTc, new Rectangle(12, 0, Math.Min(244, shTc.Width), shTc.Height), new Rectangle(0, 0, Math.Min(244, shTc.Width), shTc.Height), GraphicsUnit.Pixel);
            sg.DrawImage(shTc, new Rectangle(0, 0, 14, shTc.Height), new Rectangle(0, 0, 14, shTc.Height), GraphicsUnit.Pixel);
            // Paint crisp Japanese Kanji 霧灯駅 on the wooden eave signboard above doorway!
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
        SaveTight(Path.Combine(extSrc, "ext-cedar-tree.png"), Path.Combine(contentDir, "pl-ext-cedar.png")).Dispose();
        SaveTight(Path.Combine(extSrc, "ext-moss-rock.png"), Path.Combine(contentDir, "pl-ext-rock.png")).Dispose();

        int cw, ch, gw, gh;
        SavePairNormalized(Path.Combine(extSrc, "ext-chest.png"), Path.Combine(extSrc, "ext-chest-open.png"),
            Path.Combine(contentDir, "pl-ext-chest-closed.png"), Path.Combine(contentDir, "pl-ext-chest-open.png"), out cw, out ch);
        SavePairNormalized(Path.Combine(extSrc, "ext-gate.png"), Path.Combine(extSrc, "ext-gate-open.png"),
            Path.Combine(contentDir, "pl-ext-gate-locked.png"), Path.Combine(contentDir, "pl-ext-gate-open.png"), out gw, out gh);

        // Space the 2 gate pillars out to exact 3-tile [22..24, 13] geometry (92px wide: left pillar in [22,13], 44px clear [23,13] passage, right pillar in [24,13]) at 1:1 native pixels!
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
                // Left pillar at x=2..20, Right pillar at x=outW-2-pilW..outW-3
                ggl.DrawImage(gl, new Rectangle(2, 0, pilW, sh), new Rectangle(0, 0, pilW, sh), GraphicsUnit.Pixel);
                ggl.DrawImage(gl, new Rectangle(outW - 2 - pilW, 0, pilW, sh), new Rectangle(sw - pilW, 0, pilW, sh), GraphicsUnit.Pixel);
                ggo.DrawImage(go, new Rectangle(2, 0, pilW, sh), new Rectangle(0, 0, pilW, sh), GraphicsUnit.Pixel);
                ggo.DrawImage(go, new Rectangle(outW - 2 - pilW, 0, pilW, sh), new Rectangle(sw - pilW, 0, pilW, sh), GraphicsUnit.Pixel);
                // Center brass lock medallion + extended 1:1 horizontal brass crossbar on locked state!
                int midSrcW = sw - pilW * 2;
                int midDstX = (outW - midSrcW) / 2;
                ggl.DrawImage(gl, new Rectangle(midDstX, 0, midSrcW, sh), new Rectangle(pilW, 0, midSrcW, sh), GraphicsUnit.Pixel);
                // Fill the two 15px horizontal bar extensions cleanly from a 3px bar slice right next to left/right hinges!
                for (int x = 2 + pilW; x < midDstX + 2; x++) {
                    for (int y = 0; y < sh; y++) wl.SetPixel(x, y, gl.GetPixel(pilW + 2, y));
                }
                for (int x = midDstX + midSrcW - 2; x < outW - 2 - pilW; x++) {
                    for (int y = 0; y < sh; y++) wl.SetPixel(x, y, gl.GetPixel(sw - pilW - 3, y));
                }
                gl.Dispose(); go.Dispose();
                wl.Save(Path.Combine(contentDir, "pl-ext-gate-locked.png"), ImageFormat.Png);
                wo.Save(Path.Combine(contentDir, "pl-ext-gate-open.png"), ImageFormat.Png);
            }
        }
    }
}
