$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force "e:\jrpg\art-src\pixellab\ch5-trail" | Out-Null
Copy-Item -Force "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\.system_generated\steps\3624\media_0.png" "e:\jrpg\art-src\pixellab\ch5-trail\trail-clocktower-facade.png"
Copy-Item -Force "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\.system_generated\steps\3625\media_0.png" "e:\jrpg\art-src\pixellab\ch5-trail\trail-archive-rear.png"
Copy-Item -Force "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\.system_generated\steps\3626\media_0.png" "e:\jrpg\art-src\pixellab\ch5-trail\trail-signpost.png"

$cs = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class TrailSpritesCompiler {
    static void SaveTight(string inP, string outP) {
        using (var src = new Bitmap(inP)) {
            int minX = src.Width, minY = src.Height, maxX = -1, maxY = -1;
            for (int y = 0; y < src.Height; y++)
                for (int x = 0; x < src.Width; x++)
                    if (src.GetPixel(x, y).A > 20) {
                        if (x < minX) minX = x; if (y < minY) minY = y;
                        if (x > maxX) maxX = x; if (y > maxY) maxY = y;
                    }
            int w = maxX - minX + 1, h = maxY - minY + 1;
            using (var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb))
            using (var g = Graphics.FromImage(dst)) {
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.PixelOffsetMode = PixelOffsetMode.Half;
                g.DrawImage(src, new Rectangle(0, 0, w, h), new Rectangle(minX, minY, w, h), GraphicsUnit.Pixel);
                dst.Save(outP, ImageFormat.Png);
                Console.WriteLine(Path.GetFileName(outP) + " -> " + w + "x" + h);
            }
        }
    }
    public static void Run(string srcDir, string contentDir) {
        SaveTight(Path.Combine(srcDir, "trail-clocktower-facade.png"), Path.Combine(contentDir, "pl-trail-clocktower.png"));
        SaveTight(Path.Combine(srcDir, "trail-archive-rear.png"),      Path.Combine(contentDir, "pl-trail-archive-rear.png"));
        SaveTight(Path.Combine(srcDir, "trail-signpost.png"),          Path.Combine(contentDir, "pl-trail-signpost.png"));
    }
}
"@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing
[TrailSpritesCompiler]::Run("e:\jrpg\art-src\pixellab\ch5-trail", "e:\jrpg\godot\content")
