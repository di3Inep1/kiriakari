param([string]$OutDir = "$env:TEMP\kiriakari-preview")

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing
$content = "e:\jrpg\godot\content"
$scratch = $OutDir; New-Item -ItemType Directory -Force $scratch | Out-Null
$world = Get-Content "$content\world.json" -Raw -Encoding UTF8 | ConvertFrom-Json

$mio = [System.Drawing.Bitmap]::new("$content\mio-walk-v2.png")
$npcs = [System.Drawing.Bitmap]::new("$content\sprites.png")
$ports = [System.Drawing.Bitmap]::new("$content\portraits.png")

function Render-TilemapZone([string]$zoneName, [bool]$unlocked, $mioPositions, [int]$zoom, [string]$outPath) {
  $m = $world.maps.$zoneName
  $z = $world.story.zones.$zoneName
  $W = [int]$m.width * 32; $H = [int]$m.height * 32
  $bmp = [System.Drawing.Bitmap]::new($W, $H, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

  # 1. Render actual TileMapLayer cells exactly as Godot 4.7 MapView.build_tilemap_layers() does!
  $sources = @{}
  foreach ($s in $m.tilemap.sources) {
    $sources[[int]$s.id] = [System.Drawing.Bitmap]::new("$content\$($s.atlas).png")
  }
  foreach ($layer in ($m.tilemap.layers | Sort-Object z)) {
    foreach ($c in $layer.cells) {
      $tx = [int]$c[0]; $ty = [int]$c[1]; $sid = [int]$c[2]; $ax = [int]$c[3]; $ay = [int]$c[4]
      $atlas = $sources[$sid]
      $g.DrawImage($atlas, (New-Object System.Drawing.Rectangle ($tx*32), ($ty*32), 32, 32),
        (New-Object System.Drawing.Rectangle ($ax*32), ($ay*32), 32, 32), [System.Drawing.GraphicsUnit]::Pixel)
    }
  }
  foreach ($kv in $sources.Values) { $kv.Dispose() }

  # 2. Y-sort scenery + buildings + props + NPCs + Mio exactly as MapView.rebuild() does!
  $items = New-Object System.Collections.ArrayList
  foreach ($grp in @("scenery", "buildings", "props")) {
    if (-not $m.$grp) { continue }
    foreach ($p in $m.$grp) {
      $useVar = $unlocked -and ($p.clearFlag -or $p.solved)
      $artName = if ($useVar -and $p.variant) { $p.variant } else { $p.art }
      [void]$items.Add([PSCustomObject]@{
        Depth = [double]$p.depth; Kind = "sprite"; Art = $artName;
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
      # Subtle contact shadow under floor props
      $sb = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(72, 6, 10, 16))
      $g.FillRectangle($sb, $it.X + 2, $it.Y + $it.H - 3, [Math]::Max(4, $it.W - 4), 4)
      $sb.Dispose()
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

  # Warm atmospheric lighting pools from map.lights!
  if ($m.lights) {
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

function Draw-9Slice([System.Drawing.Graphics]$g, [System.Drawing.Bitmap]$tex, [int]$m, [int]$dx, [int]$dy, [int]$dw, [int]$dh) {
  $tw = $tex.Width; $th = $tex.Height
  $sx = @(0, $m, ($tw - $m), $tw); $sy = @(0, $m, ($th - $m), $th)
  $tx = @($dx, ($dx + $m), ($dx + $dw - $m), ($dx + $dw)); $ty = @($dy, ($dy + $m), ($dy + $dh - $m), ($dy + $dh))
  for ($r = 0; $r -lt 3; $r++) {
    for ($c = 0; $c -lt 3; $c++) {
      $sw = $sx[$c+1] - $sx[$c]; $sh = $sy[$r+1] - $sy[$r]
      $ow = $tx[$c+1] - $tx[$c]; $oh = $ty[$r+1] - $ty[$r]
      if ($sw -gt 0 -and $sh -gt 0 -and $ow -gt 0 -and $oh -gt 0) {
        $g.DrawImage($tex, (New-Object System.Drawing.Rectangle $tx[$c], $ty[$r], $ow, $oh),
          (New-Object System.Drawing.Rectangle $sx[$c], $sy[$r], $sw, $sh), [System.Drawing.GraphicsUnit]::Pixel)
      }
    }
  }
}

Render-TilemapZone "station-office" $false @(,@(6, 8, 3)) 2 "$scratch\pl-final-office-ingame.png"
Render-TilemapZone "station-office" $true  @(@(2,3,0),@(4,3,0),@(6,3,0),@(8,3,0),@(10,5,0),@(1,5,0),@(4,7,0),@(7,7,0),@(9,7,0),@(11,7,0),@(12,7,0)) 2 "$scratch\pl-final-office-states.png"
Render-TilemapZone "station"        $false @(,@(17, 10, 2)) 1 "$scratch\pl-final-station-ingame.png"
Render-TilemapZone "station"        $true  @(@(6,8,3),@(11,7,0),@(12,7,0),@(28,9,0),@(23,13,0),@(23,17,0)) 1 "$scratch\pl-final-station-states.png"

# Render Full In-Game PixelLab HUD + Dialogue Mockup over station!
$stBase = [System.Drawing.Bitmap]::new("$scratch\pl-final-station-ingame.png")
$hudImg = [System.Drawing.Bitmap]::new(960, 540, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$hg = [System.Drawing.Graphics]::FromImage($hudImg)
$hg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$hg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
$hg.DrawImage($stBase, (New-Object System.Drawing.Rectangle 0, 0, 960, 540), (New-Object System.Drawing.Rectangle 80, 40, 814, 458), [System.Drawing.GraphicsUnit]::Pixel)

$uiPanel   = [System.Drawing.Bitmap]::new("$content\pl-ui-panel.png")
$uiPlaque  = [System.Drawing.Bitmap]::new("$content\pl-ui-plaque.png")
$uiSlate   = [System.Drawing.Bitmap]::new("$content\pl-ui-btn-slate.png")
$uiAmber   = [System.Drawing.Bitmap]::new("$content\pl-ui-btn-amber.png")
$uiSlot    = [System.Drawing.Bitmap]::new("$content\pl-ui-slot.png")
$orbInsp   = [System.Drawing.Bitmap]::new("$content\pl-ui-orb-inspect.png")
$orbPres   = [System.Drawing.Bitmap]::new("$content\pl-ui-orb-present.png")
$stStickB  = [System.Drawing.Bitmap]::new("$content\pl-ui-stick-base.png")
$stStickK  = [System.Drawing.Bitmap]::new("$content\pl-ui-stick-knob.png")

$pfc = New-Object System.Drawing.Text.PrivateFontCollection
$pfc.AddFontFile("$content\KiriakariUI.ttf")
$fTitle = [System.Drawing.Font]::new($pfc.Families[0], 17, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$fBody  = [System.Drawing.Font]::new($pfc.Families[0], 15, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$goldBr = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(255, 242, 214, 153))
$ivoryBr = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(255, 242, 232, 210))

# Top-left area plaque + top-right Bag / Journal + bottom-left Stick + bottom-right Orbs + Dialogue Window w/ Ren Portrait!
Draw-9Slice $hg $uiPlaque 10 18 14 140 38
$hg.DrawString("雾灯车站", $fTitle, $goldBr, 36, 22)
Draw-9Slice $hg $uiSlate 8 808 14 66 38
$hg.DrawString("背包", $fBody, $ivoryBr, 824, 23)
Draw-9Slice $hg $uiSlate 8 882 14 66 38
$hg.DrawString("手记", $fBody, $ivoryBr, 898, 23)

$hg.DrawImage($stStickB, 22, 250, 108, 108)
$hg.DrawImage($stStickK, 56, 284, 40, 40)
$hg.DrawImage($orbPres, 788, 272, 66, 66)
$hg.DrawImage($orbInsp, 864, 258, 80, 80)

# Bottom PixelLab 9-Slice Dialogue Box with crisp 32-bit Ren Portrait!
Draw-9Slice $hg $uiPanel 22 48 364 864 164
Draw-9Slice $hg $uiSlot 10 70 386 108 108
$hg.DrawImage($ports, (New-Object System.Drawing.Rectangle 76, 392, 96, 96), (New-Object System.Drawing.Rectangle 0, 128, 128, 128), [System.Drawing.GraphicsUnit]::Pixel)
$hg.DrawString("莲 · 雾灯车站值班员", $fTitle, $goldBr, 196, 388)
$hg.DrawString('“末班车早就过去了……想要穿过南侧闸口下镇子，得先进站务室把引灯点亮。”', $fBody, $ivoryBr, 196, 422)
Draw-9Slice $hg $uiAmber 8 776 474 112 36
$hg.DrawString("继续", $fBody, $ivoryBr, 815, 483)

$hg.Dispose(); $stBase.Dispose()
$hudImg.Save("$scratch\pl-final-hud-dialogue.png", [System.Drawing.Imaging.ImageFormat]::Png)
$hudImg.Dispose()
foreach ($d in @($uiPanel,$uiPlaque,$uiSlate,$uiAmber,$uiSlot,$orbInsp,$orbPres,$stStickB,$stStickK,$fTitle,$fBody,$goldBr,$ivoryBr,$mio,$npcs,$ports)) { $d.Dispose() }
Write-Host "Rendered all 5 PixelLab final verification previews!"


