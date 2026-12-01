$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$content = "e:\jrpg\godot\content"
$scratch = "C:\Users\Administrator\.gemini\antigravity\brain\cd6c2398-c690-4e6e-badf-e961cfb2dfe3\scratch"
$world = Get-Content "$content\world.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$mio = [System.Drawing.Bitmap]::new("$content\mio-walk-v2.png")
$npcs = [System.Drawing.Bitmap]::new("$content\sprites.png")

function Render-Zone([string]$zoneName, [bool]$isEcho, $mioPositions, [int]$zoom, [string]$outPath) {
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
      if ($p.phase -and (($p.phase -eq "echo" -and -not $isEcho) -or ($p.phase -eq "present" -and $isEcho))) { continue }
      $useVar = ($p.echoVariant -and -not $isEcho)
      $artName = if ($useVar -and $p.variant) { $p.variant } else { $p.art }
      [void]$items.Add([PSCustomObject]@{
        Depth = [double]$p.depth; Kind = "sprite"; Art = $artName; Thread = $p.thread;
        X = [int]$p.at[0]; Y = [int]$p.at[1]; W = [int]$p.extent[0]; H = [int]$p.extent[1]
      })
    }
  }
  foreach ($obj in $z.objects) {
    if ($null -ne $obj.character) {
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
      if ($it.Thread) {
        $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(220, 185, 155, 113), 1)
        $g.DrawLine($pen, [int]$it.Thread[0], [int]$it.Thread[1], [int]$it.Thread[0], [int]$it.Thread[2])
        $pen.Dispose()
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

  if ($m.lights) {
    foreach ($l in $m.lights) {
      $cx = ([double]$l.x + 0.5) * 32.0; $cy = ([double]$l.y + 0.57) * 32.0
      $rad = $(if ($l.radius) { [double]$l.radius } else { 2.0 }) * 32.0
      $pow = $(if ($l.power) { [double]$l.power } else { 0.18 })
      $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
      $gp.AddEllipse([float]($cx - $rad), [float]($cy - $rad), [float]($rad * 2), [float]($rad * 2))
      $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush $gp
      $pgb.CenterColor = [System.Drawing.Color]::FromArgb([int][Math]::Min(160, $pow * 340), 255, 196, 98)
      $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 170, 70))
      $g.FillPath($pgb, $gp)
      $pgb.Dispose(); $gp.Dispose()
    }
  }
  $g.Dispose()

  if ($zoom -gt 1) {
    $zb = [System.Drawing.Bitmap]::new($W * $zoom, $H * $zoom, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $zg = [System.Drawing.Graphics]::FromImage($zb)
    $zg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $zg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $zg.DrawImage($bmp, 0, 0, $W * $zoom, $H * $zoom)
    $zg.Dispose(); $bmp.Dispose()
    $zb.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png); $zb.Dispose()
  } else {
    $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
  }
}

Render-Zone "town"           $false @(@(9,24,1),@(26,24,2),@(12,14,1)) 1 "$scratch\pl-ch2-town-present.png"
Render-Zone "town"           $true  @(@(8,24,3),@(27,24,3),@(26,9,3))  1 "$scratch\pl-ch2-town-echo.png"
Render-Zone "town-east-home" $false @(@(4,7,3),@(4,3,0),@(2,3,3))      2 "$scratch\pl-ch2-room-east.png"
Render-Zone "town-sw-home"   $false @(@(4,7,3),@(4,3,3),@(4,5,1))      2 "$scratch\pl-ch2-room-sw.png"
Render-Zone "town-se-shop"   $false @(@(4,7,3),@(4,4,3),@(1,4,3))      2 "$scratch\pl-ch2-room-se.png"

$mio.Dispose(); $npcs.Dispose()
Write-Host "Rendered all 5 Chapter 2 expansion verification previews!"
