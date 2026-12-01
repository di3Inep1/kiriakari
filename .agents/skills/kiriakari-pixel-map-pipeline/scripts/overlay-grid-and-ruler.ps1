param(
  [Parameter(Mandatory=$true)][string]$ImagePath,
  [Parameter(Mandatory=$true)][int]$WidthTiles,
  [Parameter(Mandatory=$true)][int]$HeightTiles,
  [Parameter(Mandatory=$true)][string]$GridOut,
  [string]$RulerOut = ""
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$img = [System.Drawing.Bitmap]::FromFile($ImagePath)
$ratio = $img.Width / [double]$img.Height
$target = $WidthTiles / [double]$HeightTiles
Write-Host ("Master size: {0}x{1} | ratio={2:N4} | target {3}/{4}={5:N4}" -f $img.Width, $img.Height, $ratio, $WidthTiles, $HeightTiles, $target)

# 1. Exact WxH cyan grid overlay on full-res master
$ov = New-Object System.Drawing.Bitmap $img.Width, $img.Height
$g = [System.Drawing.Graphics]::FromImage($ov)
$g.DrawImage($img, 0, 0, $img.Width, $img.Height)
$pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(190, 0, 235, 255)), 2
for ($x = 0; $x -le $WidthTiles; $x++) {
  $px = [int][Math]::Round($x * $img.Width / [double]$WidthTiles)
  $g.DrawLine($pen, $px, 0, $px, $img.Height)
}
for ($y = 0; $y -le $HeightTiles; $y++) {
  $py = [int][Math]::Round($y * $img.Height / [double]$HeightTiles)
  $g.DrawLine($pen, 0, $py, $img.Width, $py)
}
$ov.Save($GridOut, [System.Drawing.Imaging.ImageFormat]::Png)
$pen.Dispose(); $g.Dispose(); $ov.Dispose()
Write-Host "Grid overlay saved: $GridOut"

# 2. Optional 2x nearest-neighbor pixel ruler at exact 32px/tile native resolution (for surgical crop reading)
if ($RulerOut) {
  $nw = $WidthTiles * 32
  $nh = $HeightTiles * 32
  $native = New-Object System.Drawing.Bitmap $nw, $nh
  $ng = [System.Drawing.Graphics]::FromImage($native)
  $ng.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $ng.DrawImage($img, 0, 0, $nw, $nh)
  $ng.Dispose()

  $ruler = New-Object System.Drawing.Bitmap ($nw * 2), ($nh * 2)
  $rg = [System.Drawing.Graphics]::FromImage($ruler)
  $rg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $rg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
  $rg.DrawImage($native, 0, 0, $nw * 2, $nh * 2)

  $subPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(55, 255, 255, 100)), 1
  $majPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(165, 0, 235, 255)), 1
  for ($x = 0; $x -le $nw; $x += 8) { $rg.DrawLine($subPen, $x * 2, 0, $x * 2, $nh * 2) }
  for ($y = 0; $y -le $nh; $y += 8) { $rg.DrawLine($subPen, 0, $y * 2, $nw * 2, $y * 2) }
  for ($x = 0; $x -le $nw; $x += 32) { $rg.DrawLine($majPen, $x * 2, 0, $x * 2, $nh * 2) }
  for ($y = 0; $y -le $nh; $y += 32) { $rg.DrawLine($majPen, 0, $y * 2, $nw * 2, $y * 2) }

  $font = New-Object System.Drawing.Font 'Consolas', 8, ([System.Drawing.FontStyle]::Bold)
  $tb = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(240, 255, 255, 0))
  for ($x = 0; $x -lt $nw; $x += 32) { $rg.DrawString("$x", $font, $tb, $x * 2 + 2, 2) }
  for ($y = 0; $y -lt $nh; $y += 32) { $rg.DrawString("$y", $font, $tb, 2, $y * 2 + 2) }

  $ruler.Save($RulerOut, [System.Drawing.Imaging.ImageFormat]::Png)
  $font.Dispose(); $tb.Dispose(); $subPen.Dispose(); $majPen.Dispose()
  $rg.Dispose(); $ruler.Dispose(); $native.Dispose()
  Write-Host "2x pixel ruler saved: $RulerOut"
}

$img.Dispose()
