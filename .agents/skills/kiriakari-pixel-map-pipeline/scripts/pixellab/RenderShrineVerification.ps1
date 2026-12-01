param([string]$OutDir = "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\scratch")

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$content = "e:\jrpg\godot\content"
New-Item -ItemType Directory -Force $OutDir | Out-Null
$world = Get-Content "$content\world.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$mio  = [System.Drawing.Bitmap]::new("$content\mio-walk-v2.png")
$npcs = [System.Drawing.Bitmap]::new("$content\sprites.png")

function Render-Shrine([string]$phase, [bool]$solved, $mioPositions, [int]$zoom, [string]$outPath) {
  $m = $world.maps.shrine
  $z = $world.story.zones.shrine
  $W = [int]$m.width * 32; $H = [int]$m.height * 32
  $bmp = [System.Drawing.Bitmap]::new($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

  # 1. TileMapLayer cells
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

  # 2. Y-sort scenery + buildings + props + NPCs + Mio
  $items = New-Object System.Collections.ArrayList
  foreach ($grp in @("scenery", "buildings", "props")) {
    if (-not $m.$grp) { continue }
    foreach ($p in $m.$grp) {
      if ($p.phase -and $p.phase -ne $phase) { continue }
      $useVar = ($solved -and $p.solved)
      $artName = if ($useVar -and $p.variant) { $p.variant } else { $p.art }
      [void]$items.Add([PSCustomObject]@{
        Depth = [double]$p.depth; Kind = "sprite"; Art = $artName;
        X = [int]$p.at[0]; Y = [int]$p.at[1]; W = [int]$p.extent[0]; H = [int]$p.extent[1]; IsTorii = ($p.id -eq "entrance-torii")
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
  foreach ($mp in $mioPositions) {
    $tx = [int]$mp[0]; $ty = [int]$mp[1]; $dir = [int]$mp[2]
    [void]$items.Add([PSCustomObject]@{ Depth = ($ty + 0.92) * 32.0; Kind = "mio"; TX = $tx; TY = $ty; Dir = $dir })
  }

  foreach ($it in ($items | Sort-Object Depth)) {
    if ($it.Kind -eq "sprite") {
      if (-not $it.IsTorii) {
        $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(62, 6, 10, 16))
        $g.FillRectangle($sb, $it.X + 4, $it.Y + $it.H - 3, [Math]::Max(4, $it.W - 8), 4)
        $sb.Dispose()
      }
      $pb = [System.Drawing.Bitmap]::new("$content\$($it.Art).png")
      $g.DrawImage($pb, $it.X, $it.Y, $it.W, $it.H)
      $pb.Dispose()
    } elseif ($it.Kind -eq "npc") {
      $ax = ($it.TX + 0.5) * 32.0; $ay = ($it.TY + 0.92) * 32.0
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 14, 20))
      $g.FillEllipse($sb, [float]($ax - 9), [float]($ay - 4), 18.0, 7.0); $sb.Dispose()
      $g.DrawImage($npcs, (New-Object System.Drawing.Rectangle ([int][Math]::Round($ax - 14)), ([int][Math]::Round($ay - 56)), 28, 56),
        (New-Object System.Drawing.Rectangle ($it.CharIdx * 28), ($it.Dir * 56), 28, 56), [System.Drawing.GraphicsUnit]::Pixel)
    } else {
      $ax = ($it.TX + 0.5) * 32.0; $ay = ($it.TY + 0.92) * 32.0
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 14, 20))
      $g.FillEllipse($sb, [float]($ax - 9), [float]($ay - 4), 18.0, 7.0); $sb.Dispose()
      $g.DrawImage($mio, (New-Object System.Drawing.Rectangle ([int][Math]::Round($ax - 18)), ([int][Math]::Round($ay - 60)), 36, 60),
        (New-Object System.Drawing.Rectangle 0, ($it.Dir * 60), 36, 60), [System.Drawing.GraphicsUnit]::Pixel)
    }
  }

  # 3. Warm atmospheric lights
  foreach ($l in $m.lights) {
    if ($l.shrine -and -not $solved) { continue }
    $cx = ([double]$l.x + 0.5) * 32.0
    $cy = ([double]$l.y + 0.57) * 32.0
    $rad = $(if ($l.radius) { [double]$l.radius } else { 1.6 }) * 32.0
    $pow = $(if ($l.power) { [double]$l.power } else { 0.2 })
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $gp.AddEllipse([float]($cx - $rad), [float]($cy - $rad), [float]($rad * 2), [float]($rad * 2))
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush $gp
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb([int][Math]::Min(165, $pow * 340), 255, 196, 98)
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 170, 70))
    $g.FillPath($pgb, $gp)
    $pgb.Dispose(); $gp.Dispose()
  }

  if ($phase -eq "echo") {
    $eb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(26, 240, 210, 145))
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

Render-Shrine "present" $false @(@(14, 20, 3), @(14, 14, 3), @(14, 8, 3)) 2 "$OutDir\pl-ch3-shrine-present.png"
Render-Shrine "echo"    $true  @(@(14, 15, 3), @(18, 15, 2))             2 "$OutDir\pl-ch3-shrine-echo-solved.png"
$mio.Dispose(); $npcs.Dispose()
