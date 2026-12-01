param(
  [Parameter(Mandatory=$true)][string]$SpecPath
)

$ErrorActionPreference = 'Stop'
$spec = Get-Content -Path $SpecPath -Raw -Encoding UTF8 | ConvertFrom-Json

$csharp = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class KiriakariLayerSlicer {
    static byte ClampByte(double v) {
        if (v < 0) return 0;
        if (v > 255) return 255;
        return (byte)Math.Round(v);
    }

    public static Bitmap CrispDownsample(string srcPath, int w, int h, double unsharpAmt) {
        using (var src = new Bitmap(srcPath)) {
            var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(dst)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.SmoothingMode = SmoothingMode.HighQuality;
                g.DrawImage(src, new Rectangle(0, 0, w, h), new Rectangle(0, 0, src.Width, src.Height), GraphicsUnit.Pixel);
            }
            if (unsharpAmt <= 0.001) return dst;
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
                            orig[(y - 1) * stride + (x - 1) * 4 + c] + 2 * orig[(y - 1) * stride + x * 4 + c] + orig[(y - 1) * stride + (x + 1) * 4 + c] +
                            2 * orig[y * stride + (x - 1) * 4 + c] + 4 * orig[y * stride + x * 4 + c] + 2 * orig[y * stride + (x + 1) * 4 + c] +
                            orig[(y + 1) * stride + (x - 1) * 4 + c] + 2 * orig[(y + 1) * stride + x * 4 + c] + orig[(y + 1) * stride + (x + 1) * 4 + c]
                        ) / 16.0;
                        double cur = orig[o + c];
                        buf[o + c] = ClampByte(cur + (cur - blur) * unsharpAmt);
                    }
                    buf[o + 3] = 255;
                }
            }
            Marshal.Copy(buf, 0, bd.Scan0, buf.Length);
            dst.UnlockBits(bd);
            return dst;
        }
    }

    public static void CropToFile(Bitmap src, int x, int y, int w, int h, string outPath) {
        using (var dst = new Bitmap(w, h, PixelFormat.Format32bppArgb))
        using (var g = Graphics.FromImage(dst)) {
            g.InterpolationMode = InterpolationMode.NearestNeighbor;
            g.DrawImage(src, new Rectangle(0, 0, w, h), new Rectangle(x, y, w, h), GraphicsUnit.Pixel);
            dst.Save(outPath, ImageFormat.Png);
        }
    }

    public static void BuildStateful(Bitmap clean, Bitmap taken, int x, int y, int w, int h,
        int bodyRelLeft, int bodyRelTop, int bodyRelRight, int bodyRelBottom, int diffThresh,
        string outFull, string outEmpty)
    {
        using (var full = new Bitmap(w, h, PixelFormat.Format32bppArgb))
        using (var empty = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
            for (int py = 0; py < h; py++) {
                for (int px = 0; px < w; px++) {
                    Color cc = clean.GetPixel(x + px, y + py);
                    Color ct = taken.GetPixel(x + px, y + py);
                    bool inBody = (px >= bodyRelLeft && px <= bodyRelRight && py >= bodyRelTop && py <= bodyRelBottom);
                    int diff = Math.Abs(cc.R - ct.R) + Math.Abs(cc.G - ct.G) + Math.Abs(cc.B - ct.B);
                    if (inBody) {
                        full.SetPixel(px, py, cc);
                        empty.SetPixel(px, py, ct);
                    } else {
                        full.SetPixel(px, py, diff > diffThresh ? cc : Color.Transparent);
                        empty.SetPixel(px, py, Color.Transparent);
                    }
                }
            }
            using (var copy = new Bitmap(full)) {
                for (int py = 1; py < bodyRelTop + 1 && py < h - 1; py++) {
                    for (int px = 1; px < w - 1; px++) {
                        if (copy.GetPixel(px, py).A > 0) continue;
                        bool touches =
                            copy.GetPixel(px - 1, py).A > 0 || copy.GetPixel(px + 1, py).A > 0 ||
                            copy.GetPixel(px, py - 1).A > 0 || copy.GetPixel(px, py + 1).A > 0;
                        if (touches) {
                            Color cc = clean.GetPixel(x + px, y + py);
                            int lum = (cc.R * 3 + cc.G * 6 + cc.B) / 10;
                            if (lum < 85) full.SetPixel(px, py, cc);
                        }
                    }
                }
            }
            full.Save(outFull, ImageFormat.Png);
            empty.Save(outEmpty, ImageFormat.Png);
        }
    }
}
'@

Add-Type -TypeDefinition $csharp -ReferencedAssemblies System.Drawing

$nw = [int]$spec.widthTiles * 32
$nh = [int]$spec.heightTiles * 32
$unsharp = if ($null -ne $spec.unsharp) { [double]$spec.unsharp } else { 0.45 }

$clean = [KiriakariLayerSlicer]::CrispDownsample($spec.cleanMaster, $nw, $nh, $unsharp)
$taken = if ($spec.takenMaster) { [KiriakariLayerSlicer]::CrispDownsample($spec.takenMaster, $nw, $nh, $unsharp) } else { $null }

# 1. Base ground (clean master with localized taken boxes patched beneath stateful spots)
$ground = New-Object System.Drawing.Bitmap $clean
if ($taken -and $spec.stateful) {
  $g = [System.Drawing.Graphics]::FromImage($ground)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  foreach ($st in $spec.stateful) {
    $rect = New-Object System.Drawing.Rectangle ([int]$st.x), ([int]$st.y), ([int]$st.w), ([int]$st.h)
    $g.DrawImage($taken, $rect, $rect, [System.Drawing.GraphicsUnit]::Pixel)
  }
  $g.Dispose()
}
$ground.Save($spec.groundOut, [System.Drawing.Imaging.ImageFormat]::Png)
$ground.Dispose()
Write-Host ("Ground saved: {0} ({1}x{2})" -f $spec.groundOut, $nw, $nh)

# 2. Stateful pickup / toggle layers
if ($taken -and $spec.stateful) {
  foreach ($st in $spec.stateful) {
    $th = if ($null -ne $st.diffThreshold) { [int]$st.diffThreshold } else { 26 }
    [KiriakariLayerSlicer]::BuildStateful(
      $clean, $taken, [int]$st.x, [int]$st.y, [int]$st.w, [int]$st.h,
      [int]$st.bodyRelLeft, [int]$st.bodyRelTop, [int]$st.bodyRelRight, [int]$st.bodyRelBottom,
      $th, $st.outFull, $st.outEmpty
    )
    Write-Host ("Stateful sliced: {0} & {1}" -f $st.outFull, $st.outEmpty)
  }
}

# 3. Strict-orthographic Y-sort foreground overlays
if ($spec.foregrounds) {
  foreach ($fg in $spec.foregrounds) {
    [KiriakariLayerSlicer]::CropToFile($clean, [int]$fg.x, [int]$fg.y, [int]$fg.w, [int]$fg.h, $fg.outPath)
    Write-Host ("Foreground sliced: {0}" -f $fg.outPath)
  }
}

$clean.Dispose()
if ($taken) { $taken.Dispose() }
