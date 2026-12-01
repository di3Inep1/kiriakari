param(
  [Parameter(Mandatory=$true)][string]$SpecPath,
  [Parameter(Mandatory=$true)][string]$OutPath
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$spec = Get-Content -Path $SpecPath -Raw -Encoding UTF8 | ConvertFrom-Json
$W = [int]$spec.width
$H = [int]$spec.height
$T = if ($spec.tilePx) { [int]$spec.tilePx } else { 96 }
$half = [int]($T / 2)

function ParseHex([string]$hex, [int]$a = 255) {
  $h = $hex.TrimStart('#')
  return [System.Drawing.Color]::FromArgb($a,
    [Convert]::ToInt32($h.Substring(0, 2), 16),
    [Convert]::ToInt32($h.Substring(2, 2), 16),
    [Convert]::ToInt32($h.Substring(4, 2), 16))
}

$bmp = New-Object System.Drawing.Bitmap ($W * $T), ($H * $T), ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::None
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

$bgColor = if ($spec.voidColor) { ParseHex $spec.voidColor } else { [System.Drawing.Color]::FromArgb(255, 10, 14, 24) }
$g.Clear($bgColor)

# Optional base filled regions (e.g., floor, north wall, wall caps)
if ($spec.regions) {
  foreach ($reg in $spec.regions) {
    $rx = [int][Math]::Round([double]$reg.x * $T)
    $ry = [int][Math]::Round([double]$reg.y * $T)
    $rw = [int][Math]::Round([double]$reg.w * $T)
    $rh = [int][Math]::Round([double]$reg.h * $T)
    $br = New-Object System.Drawing.SolidBrush (ParseHex $reg.color)
    $g.FillRectangle($br, $rx, $ry, $rw, $rh)
    $br.Dispose()
    if ($reg.border) {
      $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(220, 18, 14, 16)), 3
      $g.DrawRectangle($pen, $rx, $ry, $rw, $rh)
      $pen.Dispose()
    }
  }
}

# Exact integer-tile inset furniture/fixture boxes
$boxPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(220, 20, 16, 18)), 3
$font = New-Object System.Drawing.Font 'Arial', 13, ([System.Drawing.FontStyle]::Bold)
$textBr = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(245, 255, 250, 235))
$sf = New-Object System.Drawing.StringFormat
$sf.Alignment = [System.Drawing.StringAlignment]::Center
$sf.LineAlignment = [System.Drawing.StringAlignment]::Center

if ($spec.boxes) {
  foreach ($b in $spec.boxes) {
    $padX = if ($null -ne $b.padX) { [int]$b.padX } else { 6 }
    $padY = if ($null -ne $b.padY) { [int]$b.padY } else { 6 }
    $rx = [int][Math]::Round([double]$b.tx * $T) + $padX
    $ry = [int][Math]::Round([double]$b.ty * $T) + $padY
    $rw = [int][Math]::Round([double]$b.tw * $T) - ($padX * 2)
    $rh = [int][Math]::Round([double]$b.th * $T) - ($padY * 2)
    $rect = New-Object System.Drawing.Rectangle $rx, $ry, $rw, $rh
    $br = New-Object System.Drawing.SolidBrush (ParseHex $b.color)
    $g.FillRectangle($br, $rect)
    $br.Dispose()
    $g.DrawRectangle($boxPen, $rx + 1, $ry + 1, $rw - 3, $rh - 3)
    if ($b.label) {
      $rectF = New-Object System.Drawing.RectangleF ([float]$rx), ([float]$ry), ([float]$rw), ([float]$rh)
      $g.DrawString([string]$b.label, $font, $textBr, $rectF, $sf)
    }
  }
}

# Crisp cyan WxH tile grid overlay
$gridPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(145, 110, 235, 255)), 2
for ($x = 0; $x -le $W; $x++) { $g.DrawLine($gridPen, $x * $T, 0, $x * $T, $H * $T) }
for ($y = 0; $y -le $H; $y++) { $g.DrawLine($gridPen, 0, $y * $T, $W * $T, $y * $T) }

$outDir = Split-Path -Parent $OutPath
if ($outDir -and -not (Test-Path $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)

$gridPen.Dispose(); $sf.Dispose(); $textBr.Dispose(); $font.Dispose(); $boxPen.Dispose()
$g.Dispose(); $bmp.Dispose()
Write-Host ("Blueprint rendered: {0} ({1}x{2} tiles = {3}x{4}px)" -f $OutPath, $W, $H, ($W*$T), ($H*$T))
