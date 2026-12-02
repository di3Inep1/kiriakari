param([string]$OutDir = "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\scratch")

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$content = "e:\jrpg\godot\content"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$world = Get-Content "$content\world.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$mio = [System.Drawing.Bitmap]::new("$content\mio-walk-v2.png")

function Render-Room([string]$zoneName, [string]$phase, [bool]$solved, $mioPositions, [int]$zoom, [string]$outPath) {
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
  foreach ($p in $m.props) {
    if ($p.phase -and $p.phase -ne $phase) { continue }
    $useVar = $solved -and ($p.solved -eq $zoneName)
    $artName = if ($useVar -and $p.variant) { $p.variant } else { $p.art }
    [void]$items.Add([PSCustomObject]@{
      Depth = [double]$p.depth; Kind = "sprite"; Art = $artName;
      X = [int]$p.at[0]; Y = [int]$p.at[1]; W = [int]$p.extent[0]; H = [int]$p.extent[1]
    })
  }
  foreach ($mp in $mioPositions) {
    $tx = [int]$mp[0]; $ty = [int]$mp[1]; $dir = [int]$mp[2]
    [void]$items.Add([PSCustomObject]@{ Depth = ($ty + 0.92) * 32.0; Kind = "mio"; TX = $tx; TY = $ty; Dir = $dir })
  }

  foreach ($it in ($items | Sort-Object Depth)) {
    if ($it.Kind -eq "sprite") {
      $pb = [System.Drawing.Bitmap]::new("$content\$($it.Art).png")
      $g.DrawImage($pb, $it.X, $it.Y, $it.W, $it.H)
      $pb.Dispose()
    } else {
      $ax = ($it.TX + 0.5) * 32.0; $ay = ($it.TY + 0.92) * 32.0
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 14, 20))
      $g.FillEllipse($sb, [float]($ax - 9), [float]($ay - 4), 18.0, 7.0); $sb.Dispose()
      $g.DrawImage($mio, (New-Object System.Drawing.Rectangle ([int][Math]::Round($ax - 18)), ([int][Math]::Round($ay - 60)), 36, 60),
        (New-Object System.Drawing.Rectangle 0, ($it.Dir * 60), 36, 60), [System.Drawing.GraphicsUnit]::Pixel)
    }
  }

  foreach ($l in $m.lights) {
    $cx = ([double]$l.x + 0.5) * 32.0
    $cy = ([double]$l.y + 0.57) * 32.0
    $rad = $(if ($l.radius) { [double]$l.radius } else { 1.8 }) * 32.0
    $pow = $(if ($l.power) { [double]$l.power } else { 0.18 })
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $gp.AddEllipse([float]($cx - $rad), [float]($cy - $rad), [float]($rad * 2), [float]($rad * 2))
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush $gp
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb([int][Math]::Min(160, $pow * 340), 255, 196, 98)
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

Render-Room "station-office" "present" $false (,@(7, 5, 1))                  3 "$OutDir\pl-ch1-office-ticket.png"
Render-Room "archive"        "present" $false @(@(10, 15, 3), @(5, 14, 3))  2 "$OutDir\pl-ch4-archive-locked.png"
Render-Room "archive"        "echo"    $true  @(@(13, 5, 3), @(12, 14, 3))  2 "$OutDir\pl-ch4-archive-open.png"
$mio.Dispose()
