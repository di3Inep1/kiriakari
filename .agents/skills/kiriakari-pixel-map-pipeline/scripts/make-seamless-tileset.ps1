param(
  [Parameter(Mandatory=$true)][string]$RawAtlasPath,
  [Parameter(Mandatory=$true)][string]$OutAtlasPath,
  [int]$WidthTiles = 12,
  [int]$HeightTiles = 8,
  [double]$Unsharp = 0.45
)

$ErrorActionPreference = 'Stop'

$csharp = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class SeamlessTilesetCompiler {
    static byte ClampByte(double v) { return v < 0 ? (byte)0 : (v > 255 ? (byte)255 : (byte)Math.Round(v)); }

    public static Bitmap Downsample(string path, int w, int h, double amt) {
        using (var src = new Bitmap(path)) {
            var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(dst)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.DrawImage(src, new Rectangle(0, 0, w, h), new Rectangle(0, 0, src.Width, src.Height), GraphicsUnit.Pixel);
            }
            if (amt <= 0.001) return dst;
            var bd = dst.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
            int stride = bd.Stride;
            byte[] buf = new byte[stride * h];
            Marshal.Copy(bd.Scan0, buf, 0, buf.Length);
            byte[] orig = (byte[])buf.Clone();
            for (int y = 1; y < h - 1; y++) {
                for (int x = 1; x < w - 1; x++) {
                    int o = y * stride + x * 4;
                    for (int c = 0; c < 3; c++) {
                        double blur = (
                            orig[(y-1)*stride+(x-1)*4+c] + 2*orig[(y-1)*stride+x*4+c] + orig[(y-1)*stride+(x+1)*4+c] +
                            2*orig[y*stride+(x-1)*4+c] + 4*orig[y*stride+x*4+c] + 2*orig[y*stride+(x+1)*4+c] +
                            orig[(y+1)*stride+(x-1)*4+c] + 2*orig[(y+1)*stride+x*4+c] + orig[(y+1)*stride+(x+1)*4+c]
                        ) / 16.0;
                        buf[o + c] = ClampByte(orig[o + c] + (orig[o + c] - blur) * amt);
                    }
                    buf[o + 3] = 255;
                }
            }
            Marshal.Copy(buf, 0, bd.Scan0, buf.Length);
            dst.UnlockBits(bd);
            return dst;
        }
    }

    public static Bitmap TrimAndSeamless(Bitmap atlas, int x, int y, int w, int h, int tL, int tT, int tR, int tB, bool wrapX, bool wrapY, int band) {
        var cropped = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(cropped)) {
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.DrawImage(atlas, new Rectangle(0, 0, w, h), new Rectangle(x + tL, y + tT, w - tL - tR, h - tT - tB), GraphicsUnit.Pixel);
        }
        var res = cropped;
        if (wrapX) {
            var sh = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            int hx = w / 2, b = Math.Min(band, hx - 2);
            for (int py = 0; py < h; py++) for (int px = 0; px < w; px++) sh.SetPixel(px, py, res.GetPixel((px + hx) % w, py));
            for (int py = 0; py < h; py++) for (int dx = -b; dx <= b; dx++) {
                int px = hx + dx; double t = 1.0 - Math.Abs(dx) / (double)(b + 1); t = t * t * (3 - 2 * t);
                Color cs = sh.GetPixel(px, py), co = res.GetPixel(px, py);
                sh.SetPixel(px, py, Color.FromArgb(255, ClampByte(cs.R*(1-t)+co.R*t), ClampByte(cs.G*(1-t)+co.G*t), ClampByte(cs.B*(1-t)+co.B*t)));
            }
            res.Dispose(); res = sh;
        }
        if (wrapY) {
            var sh = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            int hy = h / 2, b = Math.Min(band, hy - 2);
            for (int py = 0; py < h; py++) for (int px = 0; px < w; px++) sh.SetPixel(px, py, res.GetPixel(px, (py + hy) % h));
            for (int px = 0; px < w; px++) for (int dy = -b; dy <= b; dy++) {
                int py = hy + dy; double t = 1.0 - Math.Abs(dy) / (double)(b + 1); t = t * t * (3 - 2 * t);
                Color cs = sh.GetPixel(px, py), co = res.GetPixel(px, py);
                sh.SetPixel(px, py, Color.FromArgb(255, ClampByte(cs.R*(1-t)+co.R*t), ClampByte(cs.G*(1-t)+co.G*t), ClampByte(cs.B*(1-t)+co.B*t)));
            }
            res.Dispose(); res = sh;
        }
        return res;
    }

    public static void Compile12x8(string rawPath, string outPath, double unsharp) {
        using (var raw = Downsample(rawPath, 384, 256, unsharp))
        using (var dst = new Bitmap(384, 256, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(dst)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            Action<int,int,int,int,int,int,int,int,bool,bool,int> put = (x,y,w,h,tl,tt,tr,tb,wx,wy,b) => {
                using (var p = TrimAndSeamless(raw, x, y, w, h, tl, tt, tr, tb, wx, wy, b)) g.DrawImage(p, x, y, w, h);
            };
            put(0,   0,   128, 128, 2, 2, 3, 3, true,  true,  10);
            put(128, 0,   128, 128, 3, 2, 3, 3, true,  true,  16);
            put(256, 0,   128, 64,  3, 2, 2, 2, true,  false, 8);
            put(256, 64,  128, 32,  3, 2, 2, 2, true,  false, 8);
            put(256, 96,  128, 32,  3, 2, 2, 2, true,  false, 8);
            put(0,   128, 96,  128, 1, 3, 1, 3, false, true,  6);
            put(96,  128, 128, 64,  3, 2, 3, 2, true,  false, 14);
            put(96,  192, 32,  64,  2, 3, 0, 2, false, true,  8);
            put(128, 192, 32,  64,  0, 3, 2, 2, false, true,  8);
            put(160, 192, 64,  64,  3, 3, 3, 2, false, false, 0);
            put(224, 128, 64,  64,  3, 3, 3, 3, false, false, 0);
            put(288, 128, 64,  64,  3, 3, 3, 3, false, false, 0);
            put(224, 192, 64,  64,  3, 3, 3, 2, false, false, 0);
            put(288, 192, 64,  64,  3, 3, 3, 2, true,  true,  10);
            put(352, 128, 32,  128, 3, 3, 2, 2, false, true,  12);
            dst.Save(outPath, ImageFormat.Png);
        }
    }
}
'@

Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing
$outDir = Split-Path -Parent $OutAtlasPath
if ($outDir -and -not (Test-Path $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
[SeamlessTilesetCompiler]::Compile12x8($RawAtlasPath, $OutAtlasPath, $Unsharp)
Write-Host "Seamless 32px tileset atlas compiled: $OutAtlasPath ($($WidthTiles*32)x$($HeightTiles*32))"
