param([string]$OutDir = "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\scratch")

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$content = "e:\jrpg\godot\content"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$world = Get-Content "$content\world.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$mio    = [System.Drawing.Bitmap]::new("$content\mio-walk-v2.png")
$mioSit = [System.Drawing.Bitmap]::new("$content\pl-mio-sit.png")
$npcs   = [System.Drawing.Bitmap]::new("$content\sprites.png")

function Render-Scene([string]$zoneName, [string]$phase, [bool]$chestOpen, [bool]$mioSeatedOnBench, $mioPositions, [int]$zoom, [string]$outPath) {
  $m = $world.maps.$zoneName
  $z = $world.story.zones.$zoneName
  $W = [int]$m.width * 32; $H = [int]$m.height * 32
  $bmp = [System.Drawing.Bitmap]::new($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

  $sources = @{}
  foreach ($s in $m.tilemap.sources) {
    $sources[[int]$s.id] = [System.Drawing.Bitmap]::new("$content\$($s.atlas).png")
  }
  foreach ($layer in ($m.tilemap.layers | Sort-Object z)) {
    foreach ($c in $layer.cells) {
      $tx = [int]$c[0]; $ty = [int]$c[1]; $sid = [int]$c[2]; $ax = [int]$c[3]; $ay = [int]$c[4]
      $g.DrawImage($sources[$sid], (New-Object System.Drawing.Rectangle ($tx*32), ($ty*32), 32, 32),
        (New-Object System.Drawing.Rectangle ($ax*32), ($ay*32), 32, 32), [System.Drawing.GraphicsUnit]::Pixel)
    }
  }
  foreach ($kv in $sources.Values) { $kv.Dispose() }

  $items = New-Object System.Collections.ArrayList
  foreach ($grp in @("scenery", "buildings", "props")) {
    if (-not $m.$grp) { continue }
    foreach ($p in $m.$grp) {
      if ($p.phase -and $p.phase -ne $phase) { continue }
      $useVar = $chestOpen -and ($p.clearFlag -or $p.solved)
      $artName = if ($useVar -and $p.variant) { $p.variant } else { $p.art }
      [void]$items.Add([PSCustomObject]@{
        Depth = [double]$p.depth; Kind = "sprite"; Art = $artName; Ghost = ($p.ghost -eq $true);
        X = [int]$p.at[0]; Y = [int]$p.at[1]; W = [int]$p.extent[0]; H = [int]$p.extent[1]
      })
    }
  }
  foreach ($obj in $z.objects) {
    if ($null -ne $obj.character) {
      if ($obj.phase -and $obj.phase -ne $phase) { continue }
      $ay = ([double]$obj.y + 0.92) * 32.0
      [void]$items.Add([PSCustomObject]@{
        Depth = $ay; Kind = "npc"; CharIdx = [int]$obj.character;
        TX = [int]$obj.x; TY = [int]$obj.y; Dir = $(if ($null -ne $obj.facing) { [int]$obj.facing } else { 0 })
      })
    }
  }
  if ($mioSeatedOnBench) {
    [void]$items.Add([PSCustomObject]@{ Depth = 290.0; Kind = "mio_sit"; AX = 126.0; AY = 286.0 })
  }
  foreach ($mp in $mioPositions) {
    $tx = [int]$mp[0]; $ty = [int]$mp[1]; $dir = [int]$mp[2]
    [void]$items.Add([PSCustomObject]@{ Depth = ($ty + 0.92) * 32.0; Kind = "mio"; TX = $tx; TY = $ty; Dir = $dir })
  }

  foreach ($it in ($items | Sort-Object Depth)) {
    if ($it.Kind -eq "sprite") {
      $pb = [System.Drawing.Bitmap]::new("$content\$($it.Art).png")
      if ($it.Ghost) {
        $cm = New-Object System.Drawing.Imaging.ColorMatrix
        $cm.Matrix00 = 0.84; $cm.Matrix11 = 0.93; $cm.Matrix22 = 1.0; $cm.Matrix33 = 0.44
        $ia = New-Object System.Drawing.Imaging.ImageAttributes
        $ia.SetColorMatrix($cm)
        $g.DrawImage($pb, (New-Object System.Drawing.Rectangle $it.X, $it.Y, $it.W, $it.H), 0, 0, $pb.Width, $pb.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia)
        $ia.Dispose()
      } else {
        $g.DrawImage($pb, $it.X, $it.Y, $it.W, $it.H)
      }
      $pb.Dispose()
    } elseif ($it.Kind -eq "mio_sit") {
      $g.DrawImage($mioSit, [int][Math]::Round($it.AX - $mioSit.Width / 2.0), [int][Math]::Round($it.AY - $mioSit.Height), $mioSit.Width, $mioSit.Height)
    } elseif ($it.Kind -eq "npc") {
      $ax = ($it.TX + 0.5) * 32.0; $ay = ($it.TY + 0.92) * 32.0
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 14, 20))
      $g.FillEllipse($sb, [float]($ax - 9), [float]($ay - 4), 18.0, 7.0); $sb.Dispose()
      $g.DrawImage($npcs, (New-Object System.Drawing.Rectangle ([int][Math]::Round($ax - 18)), ([int][Math]::Round($ay - 56)), 36, 56),
        (New-Object System.Drawing.Rectangle ($it.CharIdx * 36), ($it.Dir * 56), 36, 56), [System.Drawing.GraphicsUnit]::Pixel)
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
    $rad = $(if ($l.radius) { [double]$l.radius } else { 1.6 }) * 32.0
    $pow = $(if ($l.power) { [double]$l.power } else { 0.2 })
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $gp.AddEllipse([float]($cx - $rad), [float]($cy - $rad), [float]($rad * 2), [float]($rad * 2))
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush $gp
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb([int][Math]::Min(160, $pow * 340), 255, 196, 98)
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 170, 70))
    $g.FillPath($pgb, $gp)
    $pgb.Dispose(); $gp.Dispose()
  }

  if ($phase -eq "echo") {
    $eb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(24, 240, 210, 145))
    $g.FillRectangle($eb, 0, 0, $W, $H); $eb.Dispose()
  }

  $g.Dispose()
  if ($zoom -gt 1) {
    $up = [System.Drawing.Bitmap]::new($W * $zoom, $H * $zoom, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $ug = [System.Drawing.Graphics]::FromImage($up)
    $ug.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $ug.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $ug.DrawImage($bmp, 0, 0, $W * $zoom, $H * $zoom)
    $ug.Dispose(); $bmp.Dispose()
    $up.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png); $up.Dispose()
  } else {
    $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  }
  Write-Output "SAVED $outPath"
}

Render-Scene "station"      "echo"    $false $true  (,@(27, 11, 3))             2 "$OutDir\pl-p1-station-echo-bench-shed.png"
Render-Scene "station-shed" "present" $false $false @(@(4, 7, 3), @(5, 4, 3))   3 "$OutDir\pl-p1-shed-present.png"
Render-Scene "station-shed" "echo"    $true  $false (,@(4, 4, 3))               3 "$OutDir\pl-p1-shed-echo-parcel.png"
Render-Scene "town-se-shop" "echo"    $false $false @(@(6, 4, 3), @(4, 7, 3))   3 "$OutDir\pl-p1-se-shop-asumi.png"
$mio.Dispose(); $mioSit.Dispose(); $npcs.Dispose()
