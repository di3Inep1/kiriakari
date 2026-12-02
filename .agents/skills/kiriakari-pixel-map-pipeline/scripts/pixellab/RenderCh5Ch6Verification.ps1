param([string]$OutDir = "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\scratch")

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$content = "e:\jrpg\godot\content"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$world = Get-Content "$content\world.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$mio = [System.Drawing.Bitmap]::new("$content\mio-walk-v2.png")
$actors = [System.Drawing.Bitmap]::new("$content\sprites.png")

function Render-Scene([string]$zoneName, [bool]$solved, $mioPositions, $showShioriAt, [int]$zoom, [string]$outPath) {
  $m = $world.maps.$zoneName
  $W = [int]$m.width * 32; $H = [int]$m.height * 32
  $bmp = [System.Drawing.Bitmap]::new($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

  $sources = @{}
  foreach ($s in $m.tilemap.sources) { $sources[[int]$s.id] = [System.Drawing.Bitmap]::new("$content\$($s.atlas).png") }
  foreach ($layer in ($m.tilemap.layers | Sort-Object z)) {
    foreach ($c in $layer.cells) {
      $tx = [int]$c[0]; $ty = [int]$c[1]; $sid = [int]$c[2]; $ax = [int]$c[3]; $ay = [int]$c[4]
      $g.DrawImage($sources[$sid], (New-Object System.Drawing.Rectangle ($tx*32), ($ty*32), 32, 32),
        (New-Object System.Drawing.Rectangle ($ax*32), ($ay*32), 32, 32), [System.Drawing.GraphicsUnit]::Pixel)
    }
  }
  foreach ($kv in $sources.Values) { $kv.Dispose() }

  $items = New-Object System.Collections.ArrayList
  foreach ($list in @($m.buildings, $m.scenery, $m.props)) {
    foreach ($p in $list) {
      $useVar = $solved -and ($p.solved -eq $zoneName)
      $artName = if ($useVar -and $p.variant) { $p.variant } else { $p.art }
      [void]$items.Add([PSCustomObject]@{
        Depth = [double]$p.depth; Kind = "sprite"; Art = $artName;
        X = [int][Math]::Round([double]$p.at[0]); Y = [int][Math]::Round([double]$p.at[1]);
        W = [int][Math]::Round([double]$p.extent[0]); H = [int][Math]::Round([double]$p.extent[1])
      })
    }
  }
  foreach ($mp in $mioPositions) {
    $tx = [int]$mp[0]; $ty = [int]$mp[1]; $dir = [int]$mp[2]
    [void]$items.Add([PSCustomObject]@{ Depth = ($ty + 0.92) * 32.0; Kind = "mio"; TX = $tx; TY = $ty; Dir = $dir })
  }
  if ($showShioriAt) {
    [void]$items.Add([PSCustomObject]@{ Depth = ([int]$showShioriAt[1] + 0.92) * 32.0; Kind = "shiori"; TX = [int]$showShioriAt[0]; TY = [int]$showShioriAt[1]; Dir = [int]$showShioriAt[2] })
  }

  foreach ($it in ($items | Sort-Object Depth)) {
    if ($it.Kind -eq "sprite") {
      $pb = [System.Drawing.Bitmap]::new("$content\$($it.Art).png")
      $g.DrawImage($pb, $it.X, $it.Y, $it.W, $it.H)
      $pb.Dispose()
    } elseif ($it.Kind -eq "mio") {
      $ax = ($it.TX + 0.5) * 32.0; $ay = ($it.TY + 0.92) * 32.0
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 14, 20))
      $g.FillEllipse($sb, [float]($ax - 9), [float]($ay - 4), 18.0, 7.0); $sb.Dispose()
      $g.DrawImage($mio, (New-Object System.Drawing.Rectangle ([int][Math]::Round($ax - 18)), ([int][Math]::Round($ay - 60)), 36, 60),
        (New-Object System.Drawing.Rectangle 0, ($it.Dir * 60), 36, 60), [System.Drawing.GraphicsUnit]::Pixel)
    } else {
      $ax = ($it.TX + 0.5) * 32.0; $ay = ($it.TY + 0.92) * 32.0
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 14, 20))
      $g.FillEllipse($sb, [float]($ax - 9), [float]($ay - 4), 18.0, 7.0); $sb.Dispose()
      $g.DrawImage($actors, (New-Object System.Drawing.Rectangle ([int][Math]::Round($ax - 18)), ([int][Math]::Round($ay - 56)), 36, 56),
        (New-Object System.Drawing.Rectangle 36, ($it.Dir * 56), 36, 56), [System.Drawing.GraphicsUnit]::Pixel)
    }
  }

  foreach ($l in $m.lights) {
    if ($l.clockwork -and (-not $solved)) { continue }
    $cx = ([double]$l.x + 0.5) * 32.0
    $cy = ([double]$l.y + 0.57) * 32.0
    $rad = $(if ($l.radius) { [double]$l.radius } else { 2.4 }) * 32.0
    $pow = $(if ($l.power) { [double]$l.power } else { 0.22 })
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $gp.AddEllipse([float]($cx - $rad), [float]($cy - $rad), [float]($rad * 2), [float]($rad * 2))
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush $gp
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb([int][Math]::Min(165, $pow * 340), 255, 198, 96)
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 170, 70))
    $g.FillPath($pgb, $gp)
    $pgb.Dispose(); $gp.Dispose()
  }

  $g.Dispose()
  $up = [System.Drawing.Bitmap]::new($W * $zoom, $H * $zoom, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $ug = [System.Drawing.Graphics]::FromImage($up)
  $ug.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $ug.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
  $ug.DrawImage($bmp, 0, 0, $W * $zoom, $H * $zoom)
  $ug.Dispose(); $bmp.Dispose()
  $up.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png); $up.Dispose()
  Write-Output "SAVED $outPath"
}

Render-Scene "tower" $false @(@(6, 13, 3), @(9, 6, 3))  @(13, 9, 0) 2 "$OutDir\pl-ch5-tower-stopped.png"
Render-Scene "tower" $true  @(@(9, 6, 3),  @(14, 13, 0)) @(13, 9, 0) 2 "$OutDir\pl-ch5-tower-lit.png"
Render-Scene "river" $true  @(@(18, 6, 3), @(23, 11, 2)) @(26, 11, 1) 2 "$OutDir\pl-ch6-river.png"
$mio.Dispose(); $actors.Dispose()
